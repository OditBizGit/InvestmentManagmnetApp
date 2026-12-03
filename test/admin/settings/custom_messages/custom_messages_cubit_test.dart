import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/custom_messages/cubit/custom_messages_cubit.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/custom_messages/model/announcement_model.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/custom_messages/repository/announcement_repository.dart';

import 'custom_messages_test_helpers.dart';

class _FakeRepository extends AnnouncementRepository {
  _FakeRepository(this.handler) : super(dio: Dio());

  final Future<SendAnnouncementResponse> Function(SendAnnouncementRequest r)
  handler;
  final List<SendAnnouncementRequest> calls = [];

  @override
  Future<SendAnnouncementResponse> sendToInvestors(
    SendAnnouncementRequest request,
  ) {
    calls.add(request);
    return handler(request);
  }
}

SendAnnouncementResponse _ok({String message = 'Sent!', bool withData = true}) {
  return SendAnnouncementResponse(
    status: true,
    message: message,
    code: 200,
    data: withData ? AnnouncementSummary.fromJson(summaryJson()) : null,
  );
}

void main() {
  test('T10: success emits Sending then Success(message, summary)', () async {
    final repo = _FakeRepository((_) async => _ok());
    final cubit = CustomMessagesCubit(repository: repo);
    addTearDown(cubit.close);

    final states = <CustomMessagesState>[];
    final sub = cubit.stream.listen(states.add);
    addTearDown(sub.cancel);

    expect(cubit.state, isA<CustomMessagesInitial>());
    await cubit.send('Sub', 'Msg');
    await Future<void>.delayed(Duration.zero);

    expect(states, hasLength(2));
    expect(states[0], isA<CustomMessagesSending>());
    final success = states[1] as CustomMessagesSuccess;
    expect(success.message, 'Sent!');
    expect(success.summary!.activeInvestors, 10);
  });

  test('T11: failure emits Sending then Failure(message)', () async {
    final repo = _FakeRepository((_) async => throw Exception('Server says no'));
    final cubit = CustomMessagesCubit(repository: repo);
    addTearDown(cubit.close);

    final states = <CustomMessagesState>[];
    final sub = cubit.stream.listen(states.add);
    addTearDown(sub.cancel);

    await cubit.send('Sub', 'Msg');
    await Future<void>.delayed(Duration.zero);

    expect(states[0], isA<CustomMessagesSending>());
    expect((states[1] as CustomMessagesFailure).message, 'Server says no');
  });

  test('T11: unreadable error falls back to the announcement text', () async {
    final repo = _FakeRepository((_) async => throw Exception(''));
    final cubit = CustomMessagesCubit(repository: repo);
    addTearDown(cubit.close);
    await cubit.send('Sub', 'Msg');
    expect(
      (cubit.state as CustomMessagesFailure).message,
      'Failed to send announcement.',
    );
  });

  test('T12: send() while Sending is ignored, repository called once',
      () async {
    final gate = Completer<SendAnnouncementResponse>();
    final repo = _FakeRepository((_) => gate.future);
    final cubit = CustomMessagesCubit(repository: repo);
    addTearDown(cubit.close);

    final first = cubit.send('Sub', 'Msg');
    expect(cubit.state, isA<CustomMessagesSending>());
    await cubit.send('Sub', 'Msg');
    await cubit.send('Other', 'Other');
    expect(repo.calls, hasLength(1));

    gate.complete(_ok());
    await first;
    expect(cubit.state, isA<CustomMessagesSuccess>());
  });

  test('T13: empty or whitespace values make no repository call', () async {
    final repo = _FakeRepository((_) async => _ok());
    final cubit = CustomMessagesCubit(repository: repo);
    addTearDown(cubit.close);

    await cubit.send('', 'Msg');
    await cubit.send('   ', 'Msg');
    await cubit.send('Sub', '');
    await cubit.send('Sub', ' \n\t ');
    expect(repo.calls, isEmpty);
    expect(cubit.state, isA<CustomMessagesInitial>());
  });

  test('T14: values are trimmed before the request', () async {
    final repo = _FakeRepository((_) async => _ok());
    final cubit = CustomMessagesCubit(repository: repo);
    addTearDown(cubit.close);

    await cubit.send('  Sub  ', '\n Msg line \n');
    expect(repo.calls.single.subject, 'Sub');
    expect(repo.calls.single.message, 'Msg line');
  });

  test('T34: closing the cubit mid-request does not emit or throw', () async {
    final gate = Completer<SendAnnouncementResponse>();
    final repo = _FakeRepository((_) => gate.future);
    final cubit = CustomMessagesCubit(repository: repo);

    final pending = cubit.send('Sub', 'Msg');
    await cubit.close();
    gate.complete(_ok());
    await pending; // would throw StateError on emit after close

    final gate2 = Completer<SendAnnouncementResponse>();
    final cubit2 = CustomMessagesCubit(
      repository: _FakeRepository((_) => gate2.future),
    );
    final pending2 = cubit2.send('Sub', 'Msg');
    await cubit2.close();
    gate2.completeError(Exception('late failure'));
    await pending2;
  });

  test('T35: success without data keeps the message and a null summary',
      () async {
    final repo = _FakeRepository((_) async => _ok(withData: false));
    final cubit = CustomMessagesCubit(repository: repo);
    addTearDown(cubit.close);
    await cubit.send('Sub', 'Msg');
    final success = cubit.state as CustomMessagesSuccess;
    expect(success.message, 'Sent!');
    expect(success.summary, isNull);
  });

  test('T36: empty message falls back to "Announcement sent."', () async {
    final repo = _FakeRepository((_) async => _ok(message: ''));
    final cubit = CustomMessagesCubit(repository: repo);
    addTearDown(cubit.close);
    await cubit.send('Sub', 'Msg');
    expect(
      (cubit.state as CustomMessagesSuccess).message,
      'Announcement sent.',
    );
  });

  test('T38: receive timeout shows the "may still be sending" message',
      () async {
    final repo = _FakeRepository(
      (_) async => throw DioException(
        requestOptions: RequestOptions(path: announcementPath),
        type: DioExceptionType.receiveTimeout,
      ),
    );
    final cubit = CustomMessagesCubit(repository: repo);
    addTearDown(cubit.close);
    await cubit.send('Sub', 'Msg');
    expect(
      (cubit.state as CustomMessagesFailure).message,
      CustomMessagesCubit.timeoutMessage,
    );
    expect(
      CustomMessagesCubit.timeoutMessage,
      'The announcement may still be sending. Check with the investors or the '
      'server before sending again.',
    );
  });

  test('T9: no connection shows the network text', () async {
    final repo = _FakeRepository(
      (_) async => throw DioException(
        requestOptions: RequestOptions(path: announcementPath),
        type: DioExceptionType.connectionError,
      ),
    );
    final cubit = CustomMessagesCubit(repository: repo);
    addTearDown(cubit.close);
    await cubit.send('Sub', 'Msg');
    expect(
      (cubit.state as CustomMessagesFailure).message,
      'No internet connection. Try after some time.',
    );
  });

  test('T8: server message from a DioException surfaces (Pascal too)',
      () async {
    for (final key in ['message', 'Message']) {
      final repo = _FakeRepository((_) async {
        final ro = RequestOptions(path: announcementPath);
        throw DioException(
          requestOptions: ro,
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: ro,
            statusCode: 400,
            data: {key: 'Subject is too long'},
          ),
        );
      });
      final cubit = CustomMessagesCubit(repository: repo);
      addTearDown(cubit.close);
      await cubit.send('Sub', 'Msg');
      expect(
        (cubit.state as CustomMessagesFailure).message,
        'Subject is too long',
        reason: key,
      );
    }
  });
}
