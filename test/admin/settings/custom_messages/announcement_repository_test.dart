import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/custom_messages/model/announcement_model.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/custom_messages/repository/announcement_repository.dart';
import 'package:maribel_wellness_centre_application/core/utils/api_error_message.dart';

import 'custom_messages_test_helpers.dart';

const _request = SendAnnouncementRequest(subject: 'Sub', message: 'Msg');

void main() {
  late AnnouncementFakeAdapter adapter;
  late AnnouncementRepository repository;

  void useAdapter(ResponseBody Function(RequestOptions) handler) {
    adapter = AnnouncementFakeAdapter(handler);
    repository = AnnouncementRepository(dio: fakeDio(adapter));
  }

  setUp(() => useAdapter((_) => jsonBody(okEnvelope())));

  test('T5: success POSTs the exact body and returns message + summary',
      () async {
    final result = await repository.sendToInvestors(_request);

    final options = adapter.requests.single;
    expect(options.method, 'POST');
    expect(options.path, announcementPath);
    expect(options.contentType, contains('application/json'));
    expect(options.data, {'subject': 'Sub', 'message': 'Msg'});

    expect(result.status, isTrue);
    expect(result.message, 'Announcement sent to investors.');
    expect(result.data!.activeInvestors, 10);
    expect(result.data!.investorsWithIncompletePush, 3);
  });

  test('T6: status false throws Exception with the server message', () async {
    useAdapter(
      (_) => jsonBody({'status': false, 'message': 'No active investors'}),
    );
    await expectLater(
      repository.sendToInvestors(_request),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'text',
          contains('No active investors'),
        ),
      ),
    );
  });

  test('T6: status false without message uses a fallback', () async {
    useAdapter((_) => jsonBody({'status': false}));
    await expectLater(
      repository.sendToInvestors(_request),
      throwsA(
        isA<Exception>().having(
          (e) => ApiErrorMessage.from(e, fallback: 'x'),
          'text',
          isNotEmpty,
        ),
      ),
    );
  });

  test('T7: non-Map body throws an invalid-response error', () async {
    useAdapter((_) => jsonBody([1, 2, 3]));
    await expectLater(
      repository.sendToInvestors(_request),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'text',
          contains('Invalid response'),
        ),
      ),
    );
  });

  test('T8: DioException keeps the server message (camel and Pascal)',
      () async {
    for (final key in ['message', 'Message']) {
      useAdapter((_) => jsonBody({key: 'Subject is too long'}, status: 400));
      try {
        await repository.sendToInvestors(_request);
        fail('expected DioException');
      } on DioException catch (e) {
        expect(
          ApiErrorMessage.from(e, fallback: 'fallback'),
          'Subject is too long',
          reason: key,
        );
      }
    }
  });

  test('T9: timeout and connection errors are rethrown as DioException',
      () async {
    for (final type in [
      DioExceptionType.receiveTimeout,
      DioExceptionType.connectionError,
    ]) {
      adapter = AnnouncementFakeAdapter((_) => throw StateError('unused'));
      final dio = fakeDio(adapter)
        ..httpClientAdapter = _ThrowingAdapter(type);
      repository = AnnouncementRepository(dio: dio);
      try {
        await repository.sendToInvestors(_request);
        fail('expected DioException');
      } on DioException catch (e) {
        expect(e.type, type);
        expect(ApiErrorMessage.isNetworkError(e), isTrue);
      }
    }
  });

  test('T38: the request uses a 120 s receiveTimeout, global Dio unchanged',
      () async {
    final dio = fakeDio(adapter);
    repository = AnnouncementRepository(dio: dio);
    await repository.sendToInvestors(_request);

    expect(
      adapter.requests.single.receiveTimeout,
      const Duration(seconds: 120),
    );
    expect(AnnouncementRepository.receiveTimeout, const Duration(seconds: 120));
    expect(dio.options.receiveTimeout, const Duration(seconds: 30));
  });
}

class _ThrowingAdapter implements HttpClientAdapter {
  _ThrowingAdapter(this.type);

  final DioExceptionType type;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<dynamic>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException(requestOptions: options, type: type);
  }

  @override
  void close({bool force = false}) {}
}
