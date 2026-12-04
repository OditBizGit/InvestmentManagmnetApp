import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:maribel_wellness_centre_application/auth/model/login_response_model.dart';
import 'package:maribel_wellness_centre_application/auth/repository/login_repository.dart';
import 'package:maribel_wellness_centre_application/admin/navigation/admin_nav_permissions.dart';
import 'package:maribel_wellness_centre_application/core/account/account_block_cubit.dart';
import 'package:maribel_wellness_centre_application/core/account/auth_navigation_guard.dart';
import 'package:maribel_wellness_centre_application/core/network/service_locator.dart';
import 'package:maribel_wellness_centre_application/core/network/token_refresh_service.dart';
import 'package:maribel_wellness_centre_application/core/notifications/notification_permission_policy.dart';
import 'package:maribel_wellness_centre_application/core/storage/local_storage.dart';

part 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit({
    required this._authRepository,
    required this._localStorage,
  }) : super(LoginInitial());

  final AuthRepository _authRepository;
  final LocalStorage _localStorage;

  Future<void> login({
    required String username,
    required String password,
    required String? userRole,
    String? requiredRole,
    List<String>? allowedRoles,
  }) async {
    AuthNavigationGuard.suppressAuthenticatedNavigation = false;
    AuthNavigationGuard.holdBlockedOverlay.value = false;
    emit(LoginLoading());
    try {
      final response = await _authRepository.login(
        username: username,
        password: password,
        userRole: userRole,
      );

      if (!response.status || response.data == null) {
        emit(
          LoginFailure(
            response.message.isNotEmpty ? response.message : 'Login failed',
          ),
        );
        return;
      }

      final data = response.data!;
      final selectedRole = userRole?.trim();
      if (selectedRole != null &&
          selectedRole.isNotEmpty &&
          AdminNavPermissions.normalizeRole(selectedRole) !=
              AdminNavPermissions.normalizeRole(data.userRole)) {
        emit(
          LoginFailure(
            'This account is not registered as the selected role. '
            'Please choose the correct role and try again.',
          ),
        );
        return;
      }

      if (allowedRoles != null && allowedRoles.isNotEmpty) {
        final roleAllowed = allowedRoles.any(
          (role) =>
              AdminNavPermissions.normalizeRole(role) ==
              AdminNavPermissions.normalizeRole(data.userRole),
        );
        if (!roleAllowed) {
          emit(
            LoginFailure(
              'Access denied. Only Admin, Super Admin, Financial Manager, and '
              'Marketing Manager accounts can log in here.',
            ),
          );
          return;
        }
      } else if (requiredRole != null &&
          data.userRole.toLowerCase() != requiredRole.toLowerCase()) {
        emit(
          LoginFailure(
            'Access denied. Only $requiredRole accounts can log in here.',
          ),
        );
        return;
      }

      final investorCode = data.investorCode?.trim();
      final profileImage = data.profileImage?.trim();

      // Replace any previous session with the newly returned token/data.
      await _localStorage.saveSession(
        authToken: data.token,
        refreshToken: data.refreshToken,
        userId: data.userId.toString(),
        username: data.username,
        fullName: data.fullName,
        userRole: data.userRole,
        userEmail: data.email,
        investorCode:
            (investorCode != null && investorCode.isNotEmpty)
                ? investorCode
                : null,
        profileImage:
            (profileImage != null && profileImage.isNotEmpty)
                ? profileImage
                : null,
        isActive: data.isActive,
      );

      // Ensure block state matches login even if the Dio monitor raced
      // with [saveSession]'s clear-then-write sequence.
      if (data.userRole.toLowerCase() == 'investor' &&
          getIt.isRegistered<AccountBlockCubit>()) {
        await getIt<AccountBlockCubit>().applyIsActive(data.isActive);
      }

      // The home screen asks for notification permission and registers the
      // device token once it mounts; tell it this is a fresh login.
      if (data.userRole.toLowerCase() == 'investor') {
        FreshLoginFlag.mark();
      }

      emit(LoginSuccess(response));
    } catch (e) {
      emit(
        LoginFailure(
          e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  /// Clears SharedPreferences first, then resets auth state.
  ///
  /// Sets [AuthNavigationGuard.suppressAuthenticatedNavigation] before the
  /// first await so in-flight listeners cannot open the home shell.
  ///
  /// When [revokeServerSession] is true the backend session is also revoked,
  /// best-effort and without waiting (local logout never depends on it). Pass
  /// `false` when the token is already known to be invalid (expired session).
  Future<void> logout({bool revokeServerSession = true}) async {
    AuthNavigationGuard.suppressAuthenticatedNavigation = true;
    final accessToken = _localStorage.getAuthToken();
    if (revokeServerSession &&
        accessToken != null &&
        accessToken.isNotEmpty &&
        getIt.isRegistered<TokenRefreshService>()) {
      unawaited(getIt<TokenRefreshService>().revokeSession(accessToken));
    }
    await _localStorage.clearSession();
    if (getIt.isRegistered<AccountBlockCubit>()) {
      getIt<AccountBlockCubit>().reset();
    }
    emit(LoginInitial());
  }
}
