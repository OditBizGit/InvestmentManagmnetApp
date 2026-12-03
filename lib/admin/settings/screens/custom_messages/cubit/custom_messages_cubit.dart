import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:maribel_wellness_centre_application/core/utils/api_error_message.dart';

import '../model/announcement_model.dart';
import '../repository/announcement_repository.dart';

part 'custom_messages_state.dart';

class CustomMessagesCubit extends Cubit<CustomMessagesState> {
  CustomMessagesCubit({required this.repository})
    : super(const CustomMessagesInitial());

  final AnnouncementRepository repository;

  static const String successFallback = 'Announcement sent.';
  static const String failureFallback = 'Failed to send announcement.';

  /// Shown on a send/receive timeout: the server may still be delivering, so
  /// the admin must not simply resend.
  static const String timeoutMessage =
      'The announcement may still be sending. Check with the investors or the '
      'server before sending again.';

  /// Sends [subject] and [message] (trimmed). Ignored while a send is running
  /// and when either value is empty after trimming.
  Future<void> send(String subject, String message) async {
    if (state is CustomMessagesSending) return;

    final trimmedSubject = subject.trim();
    final trimmedMessage = message.trim();
    if (trimmedSubject.isEmpty || trimmedMessage.isEmpty) return;

    emit(const CustomMessagesSending());
    try {
      final result = await repository.sendToInvestors(
        SendAnnouncementRequest(
          subject: trimmedSubject,
          message: trimmedMessage,
        ),
      );
      if (isClosed) return;
      emit(
        CustomMessagesSuccess(
          message: result.message.isNotEmpty
              ? result.message
              : successFallback,
          summary: result.data,
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(CustomMessagesFailure(message: _errorMessage(error)));
    }
  }

  String _errorMessage(Object error) {
    if (error is DioException &&
        (error.type == DioExceptionType.receiveTimeout ||
            error.type == DioExceptionType.sendTimeout)) {
      return timeoutMessage;
    }
    return ApiErrorMessage.from(error, fallback: failureFallback);
  }
}
