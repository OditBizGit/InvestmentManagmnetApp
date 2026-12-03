import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:maribel_wellness_centre_application/admin/dashboard/cubit/dashboard_cubit.dart';
import 'package:maribel_wellness_centre_application/admin/dashboard/repository/dashboard_repository.dart';
import 'package:maribel_wellness_centre_application/admin/funding&payments/cubit/funding_payments_cubit.dart';
import 'package:maribel_wellness_centre_application/admin/funding&payments/repository/funding_payments_repository.dart';
import 'package:maribel_wellness_centre_application/admin/investors/cubit/investors_cubit.dart';
import 'package:maribel_wellness_centre_application/admin/investors/repository/investors_repository.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/create_project/repository/create_project_repository.dart';
import 'package:maribel_wellness_centre_application/admin/work_progress/screens/add_update/update_phase/repository/update_phase_repository.dart';
import 'package:maribel_wellness_centre_application/auth/cubit/login_cubit.dart';
import 'package:maribel_wellness_centre_application/auth/repository/login_repository.dart';
import 'package:maribel_wellness_centre_application/core/account/account_block_cubit.dart';
import 'package:maribel_wellness_centre_application/core/account/account_status_monitor.dart';
import 'package:maribel_wellness_centre_application/core/constants/api_endpoints.dart';
import 'package:maribel_wellness_centre_application/core/network/log_redaction.dart';
import 'package:maribel_wellness_centre_application/core/utils/app_log.dart';
import 'package:maribel_wellness_centre_application/core/network/session_expiry_handler.dart';
import 'package:maribel_wellness_centre_application/core/network/token_refresh_service.dart';
import 'package:maribel_wellness_centre_application/core/notifications/notification_service.dart';
import 'package:maribel_wellness_centre_application/core/storage/local_storage.dart';
import 'package:maribel_wellness_centre_application/user/home/cubit/home_cubit.dart';
import 'package:maribel_wellness_centre_application/user/home/cubit/notifications_cubit.dart';
import 'package:maribel_wellness_centre_application/user/home/repository/home_repository.dart';
import 'package:maribel_wellness_centre_application/user/home/repository/notifications_repository.dart';
import 'package:maribel_wellness_centre_application/user/investments/cubit/investments_cubit.dart';
import 'package:maribel_wellness_centre_application/user/investments/repository/investments_repository.dart';
import 'package:maribel_wellness_centre_application/user/profile/cubit/profile_cubit.dart';
import 'package:maribel_wellness_centre_application/user/profile/repository/profile_repository.dart';
import 'package:maribel_wellness_centre_application/user/status/cubit/status_cubit.dart';
import 'package:maribel_wellness_centre_application/user/status/repository/status_repository.dart';
import 'package:maribel_wellness_centre_application/user/updates/cubit/updates_cubit.dart';
import 'package:maribel_wellness_centre_application/user/updates/repository/updates_repository.dart';

/// Global service locator instance.
final GetIt getIt = GetIt.instance;

/// Live API base URL.
const String kLiveBaseUrl = 'http://maribell.mictco.com:3052/';

/// Dummy (test) API base URL.
const String kDummyBaseUrl = 'http://103.38.50.206:3061/';

/// API base URL used by network clients / repositories.
/// Switch environment by pointing kBaseUrl at kLiveBaseUrl or kDummyBaseUrl.
const String kBaseUrl = kDummyBaseUrl;

String _normalizeBaseUrl(String url) {
  final trimmed = url.trim();
  final withoutSlash = trimmed.endsWith('/')
      ? trimmed.substring(0, trimmed.length - 1)
      : trimmed;
  return withoutSlash.toLowerCase();
}

/// Environment name for [baseUrl] ('Maribel Live' / 'Maribel Dummy'), or null
/// when it matches neither known URL. Ignores a trailing '/' and letter case.
String? environmentLabelFor(String baseUrl) {
  final normalized = _normalizeBaseUrl(baseUrl);
  if (normalized == _normalizeBaseUrl(kLiveBaseUrl)) return 'Maribel Live';
  if (normalized == _normalizeBaseUrl(kDummyBaseUrl)) return 'Maribel Dummy';
  return null;
}

/// Label for the active [kBaseUrl]; shown in the admin side drawer.
final String? kEnvironmentLabel = environmentLabelFor(kBaseUrl);

/// Builds a full URL from a stored relative path such as `/investorphotos/...`.
String? resolveMediaUrl(String? path) {
  if (path == null) return null;
  final trimmed = path.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  final base = kBaseUrl.endsWith('/')
      ? kBaseUrl.substring(0, kBaseUrl.length - 1)
      : kBaseUrl;
  return '$base${trimmed.startsWith('/') ? trimmed : '/$trimmed'}';
}

/// Registers core dependencies used by Flutter BLoC layers.
///
/// Call once from [main] before [runApp].
Future<void> setupDi() async {

  final isMobileNotificationPlatform =
      !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);

  // ── Core ──────────────────────────────────────────────────────────
  final localStorage = await LocalStorage.init();
  getIt.registerSingleton<LocalStorage>(localStorage);
  getIt.registerSingleton<AccountBlockCubit>(
    AccountBlockCubit(localStorage: localStorage),
  );

  // Named base URL for repositories / API clients resolved via GetIt.
  getIt.registerLazySingleton<String>(
    () => kBaseUrl,
    instanceName: 'baseUrl',
  );

  // ── Network ───────────────────────────────────────────────────────
  getIt.registerLazySingleton<TokenRefreshService>(
    () => TokenRefreshService(
      localStorage: getIt<LocalStorage>(),
      baseUrl: kBaseUrl,
    ),
  );

  getIt.registerLazySingleton<Dio>(() {
    final dio = Dio(
      BaseOptions(
        baseUrl: kBaseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final isPublicRequest = isPublicAuthRequest(options);

          // Never attach a (possibly stale) token to login / public auth calls.
          if (isPublicRequest) {
            options.headers.remove('Authorization');
          } else {
            // Proactive refresh shortly before the access token expires. The
            // outcome is ignored here: a rejected refresh surfaces as a 401
            // below and goes through the normal session-expiry handling.
            await getIt<TokenRefreshService>().refreshIfExpiring();

            // Always read the latest token from LocalStorage.
            final token = getIt<LocalStorage>().getAuthToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            } else {
              options.headers.remove('Authorization');
            }
          }

          appLog(requestLogLine(options), name: 'http');

          handler.next(options);
        },
        onResponse: (response, handler) {
          appLog(responseLogLine(response), name: 'http');

          AccountStatusMonitor.onResponse(response);
          handler.next(response);
        },
        onError: (error, handler) async {
          appLog(errorLogLine(error), name: 'http');

          // On a 401, try to refresh the access token and replay the request
          // once (concurrent 401s share a single refresh).
          final recovery = await getIt<TokenRefreshService>()
              .recoverFromUnauthorized(error, dio);

          final replayed = recovery.response;
          if (replayed != null) {
            handler.resolve(replayed);
            return;
          }
          final replayError = recovery.error;
          if (replayError != null) {
            handler.reject(replayError);
            return;
          }
          if (recovery.passThrough) {
            // Refresh failed temporarily (offline / server error): do not
            // log the user out.
            handler.next(error);
            return;
          }

          // Expired / invalid session handling (ignores login request and
          // stale-token 401s). Reached when the refresh token was rejected
          // or the error is not recoverable.
          SessionExpiryHandler.handleDioError(error);

          handler.next(error);
        },
      ),
    );

    return dio;
  });

  // ── Repositories ──────────────────────────────────────────────────
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepository(dio: getIt<Dio>()),
  );
  getIt.registerLazySingleton<InvestorsRepository>(
    () => InvestorsRepository(dio: getIt<Dio>()),
  );
  getIt.registerLazySingleton<InvestorPaymentRepository>(
    () => InvestorPaymentRepository(dio: getIt<Dio>()),
  );
  getIt.registerLazySingleton<ProfileRepository>(
    () => ProfileRepository(dio: getIt<Dio>()),
  );
  getIt.registerLazySingleton<HomeRepository>(
    () => HomeRepository(
      localStorage: getIt<LocalStorage>(),
      profileRepository: getIt<ProfileRepository>(),
      dio: getIt<Dio>(),
    ),
  );
  getIt.registerLazySingleton<InvestmentsRepository>(
    () => InvestmentsRepository(dio: getIt<Dio>()),
  );
  getIt.registerLazySingleton<UpdatesRepository>(
    () => UpdatesRepository(dio: getIt<Dio>()),
  );
  getIt.registerLazySingleton<AddPhaseRepository>(
    () => AddPhaseRepository(dio: getIt<Dio>()),
  );
  getIt.registerLazySingleton<DashboardRepository>(
    () => DashboardRepository(dio: getIt<Dio>()),
  );
  getIt.registerLazySingleton<StatusRepository>(
    () => StatusRepository(dio: getIt<Dio>()),
  );
  getIt.registerLazySingleton<NotificationsRepository>(
    () => NotificationsRepository(dio: getIt<Dio>()),
  );
  // getIt.registerLazySingleton<NotificationService>(
  //   () => NotificationService(
  //     notificationsRepository: getIt<NotificationsRepository>(),
  //     localStorage: getIt<LocalStorage>(),
  //   ),
  // );

  if (isMobileNotificationPlatform) {
    getIt.registerLazySingleton<NotificationService>(
          () => NotificationService(
        notificationsRepository: getIt<NotificationsRepository>(),
        localStorage: getIt<LocalStorage>(),
      ),
    );
  }

  // ── BLoC / Cubit factories ────────────────────────────────────────
  // getIt.registerFactory<LoginCubit>(
  //   () => LoginCubit(
  //     authRepository: getIt<AuthRepository>(),
  //     localStorage: getIt<LocalStorage>(),
  //     notificationService: getIt<NotificationService>(),
  //   ),
  // );

  getIt.registerFactory<LoginCubit>(
        () => LoginCubit(
      authRepository: getIt<AuthRepository>(),
      localStorage: getIt<LocalStorage>(),
      notificationService: isMobileNotificationPlatform
          ? getIt<NotificationService>()
          : null,
    ),
  );

  getIt.registerFactory<DashboardCubit>(
    () => DashboardCubit(
      phaseRepository: getIt<AddPhaseRepository>(),
      dashboardRepository: getIt<DashboardRepository>(),
    ),
  );
  getIt.registerFactory<InvestorsCubit>(
    () => InvestorsCubit(
      repository: getIt<InvestorsRepository>(),
    ),
  );
  getIt.registerFactory<FundingPaymentsCubit>(
    () => FundingPaymentsCubit(
      investorsRepository: getIt<InvestorsRepository>(),
      paymentRepository: getIt<InvestorPaymentRepository>(),
      projectRepository: ProjectRepository(dio: getIt<Dio>()),
    ),
  );
  getIt.registerFactory<HomeCubit>(
    () => HomeCubit(
      repository: getIt<HomeRepository>(),
      updatesRepository: getIt<UpdatesRepository>(),
      notificationsRepository: getIt<NotificationsRepository>(),
    ),
  );
  getIt.registerFactory<ProfileCubit>(
    () => ProfileCubit(
      repository: getIt<ProfileRepository>(),
      localStorage: getIt<LocalStorage>(),
    ),
  );
  getIt.registerFactory<InvestmentsCubit>(
    () => InvestmentsCubit(
      repository: getIt<InvestmentsRepository>(),
      localStorage: getIt<LocalStorage>(),
    ),
  );
  getIt.registerFactory<UpdatesCubit>(
    () => UpdatesCubit(
      repository: getIt<UpdatesRepository>(),
    ),
  );
  getIt.registerFactory<StatusCubit>(
    () => StatusCubit(
      repository: getIt<StatusRepository>(),
    ),
  );
  getIt.registerFactory<NotificationsCubit>(
    () => NotificationsCubit(
      repository: getIt<NotificationsRepository>(),
    ),
  );
}

/// Public auth endpoints that must not send an Authorization header.
bool isPublicAuthRequest(RequestOptions options) {
  final path = options.path;
  final fullPath = options.uri.path;
  return path.contains(ApiEndpoints.login) ||
      fullPath.contains(ApiEndpoints.login) ||
      path.contains(ApiEndpoints.refreshToken) ||
      fullPath.contains(ApiEndpoints.refreshToken);
}
