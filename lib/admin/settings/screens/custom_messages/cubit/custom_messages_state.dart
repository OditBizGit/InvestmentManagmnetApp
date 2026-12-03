part of 'custom_messages_cubit.dart';

@immutable
sealed class CustomMessagesState {
  const CustomMessagesState();
}

final class CustomMessagesInitial extends CustomMessagesState {
  const CustomMessagesInitial();
}

final class CustomMessagesSending extends CustomMessagesState {
  const CustomMessagesSending();
}

final class CustomMessagesSuccess extends CustomMessagesState {
  const CustomMessagesSuccess({required this.message, this.summary});

  final String message;

  /// Null when the server returned no usable summary.
  final AnnouncementSummary? summary;
}

final class CustomMessagesFailure extends CustomMessagesState {
  const CustomMessagesFailure({required this.message});

  final String message;
}
