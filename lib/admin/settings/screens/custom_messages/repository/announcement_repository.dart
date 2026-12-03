import 'package:dio/dio.dart';
import 'package:maribel_wellness_centre_application/core/constants/api_endpoints.dart';
import 'package:maribel_wellness_centre_application/core/utils/app_log.dart';

import '../model/announcement_model.dart';

class AnnouncementRepository {
  AnnouncementRepository({required this.dio});

  final Dio dio;

  /// A mass send can take longer than the shared 30 s timeout. Applied to this
  /// request only; the shared Dio is not changed.
  static const Duration receiveTimeout = Duration(seconds: 120);

  /// Sends [request] to all active investors.
  ///
  /// Throws `Exception(message)` when the server answers `status != true`;
  /// [DioException]s are rethrown for the cubit to map. Logs lengths, counts
  /// and HTTP status only, never the announcement text or any response text.
  Future<SendAnnouncementResponse> sendToInvestors(
    SendAnnouncementRequest request,
  ) async {
    final subjectLength = request.subject.length;
    final messageLength = request.message.length;
    appLog(
      'Announcement send: subjectLength=$subjectLength '
      'messageLength=$messageLength',
    );

    try {
      final response = await dio.post(
        ApiEndpoints.sendAnnouncementToInvestors,
        data: request.toJson(),
        options: Options(receiveTimeout: receiveTimeout),
      );

      final body = response.data;
      if (body is! Map) {
        appLog(
          'Announcement send failed: httpStatus=${response.statusCode}',
        );
        throw Exception('Invalid response received from the server.');
      }

      final result = SendAnnouncementResponse.fromJson(
        Map<String, dynamic>.from(body),
      );
      if (!result.status) {
        appLog(
          'Announcement send failed: httpStatus=${response.statusCode}',
        );
        throw Exception(
          result.message.isNotEmpty
              ? result.message
              : 'Failed to send announcement.',
        );
      }

      final summary = result.data;
      if (summary == null) {
        appLog(
          'Announcement send result: status=${result.status} '
          'code=${result.code} summary=missing',
        );
      } else {
        appLog(
          'Announcement send result: status=${result.status} '
          'code=${result.code} '
          'activeInvestors=${summary.activeInvestors} '
          'emailsSent=${summary.emailsSent} '
          'emailsFailed=${summary.emailsFailed} '
          'emailsSkipped=${summary.emailsSkipped} '
          'notificationsSaved=${summary.inAppNotificationsSaved} '
          'pushAttempted=${summary.pushDevicesAttempted} '
          'pushSucceeded=${summary.pushDevicesSucceeded}',
        );
      }
      return result;
    } on DioException catch (e) {
      final httpStatus = e.response?.statusCode;
      appLog('Announcement send failed: httpStatus=$httpStatus');
      rethrow;
    }
  }
}
