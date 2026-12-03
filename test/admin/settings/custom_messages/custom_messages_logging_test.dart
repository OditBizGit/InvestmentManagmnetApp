import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/custom_messages/cubit/custom_messages_cubit.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/custom_messages/repository/announcement_repository.dart';

import '../../../core/no_sensitive_logging_test.dart'
    show logCalls, sensitive, rawLog, ungatedPrints;
import 'custom_messages_test_helpers.dart';

const _subject = 'DISTINCT-SUBJECT-7f3a';
const _message = 'DISTINCT-MESSAGE-body-91bc';
const _serverMessage = 'DISTINCT-SERVER-MESSAGE-5d2e';

void main() {
  late LogCapture capture;

  setUp(() => capture = LogCapture());
  tearDown(() => capture.dispose());

  Future<CustomMessagesCubit> run(
    ResponseBody Function(RequestOptions) handler,
  ) async {
    final repo = AnnouncementRepository(
      dio: fakeDio(AnnouncementFakeAdapter(handler)),
    );
    final cubit = CustomMessagesCubit(repository: repo);
    addTearDown(cubit.close);
    await cubit.send(' $_subject ', '$_message\n');
    return cubit;
  }

  void expectNoContent() {
    final all = capture.lines.join('\n');
    expect(all, isNot(contains(_subject)));
    expect(all, isNot(contains(_message)));
    expect(all, isNot(contains(_serverMessage)));
    expect(all, isNot(contains('DISTINCT')));
  }

  test('T31: success logs lengths before and counts after', () async {
    await run(
      (_) => jsonBody(okEnvelope(message: _serverMessage)),
    );

    expect(capture.lines, hasLength(2));
    expect(
      capture.lines[0],
      'Announcement send: subjectLength=${_subject.length} '
      'messageLength=${_message.length}',
    );
    expect(
      capture.lines[1],
      'Announcement send result: status=true code=200 activeInvestors=10 '
      'emailsSent=8 emailsFailed=1 emailsSkipped=1 notificationsSaved=9 '
      'pushAttempted=7 pushSucceeded=6',
    );
    expectNoContent();
  });

  test('T31/T32: HTTP failure logs the status only, never the body', () async {
    final cubit = await run(
      (_) => jsonBody({'Message': _serverMessage, 'detail': _message}, status: 400),
    );

    expect(cubit.state, isA<CustomMessagesFailure>());
    expect(capture.lines, hasLength(2));
    expect(capture.lines[1], 'Announcement send failed: httpStatus=400');
    expectNoContent();
  });

  test('T32: status false logs no server message', () async {
    await run((_) => jsonBody({'status': false, 'message': _serverMessage}));

    expect(capture.lines, hasLength(2));
    expect(capture.lines[1], startsWith('Announcement send failed:'));
    expectNoContent();
  });

  test('T32: timeout logs no exception text', () async {
    final dio = fakeDio(AnnouncementFakeAdapter((_) => jsonBody(okEnvelope())))
      ..httpClientAdapter = _FailingAdapter();
    final cubit = CustomMessagesCubit(
      repository: AnnouncementRepository(dio: dio),
    );
    addTearDown(cubit.close);
    await cubit.send(_subject, _message);

    expect(cubit.state, isA<CustomMessagesFailure>());
    expect(capture.lines, hasLength(2));
    expect(capture.lines[1], 'Announcement send failed: httpStatus=null');
    expectNoContent();
  });

  test('T33: custom_messages sources add no sensitive or raw log calls', () {
    final dir = Directory(
      'lib/admin/settings/screens/custom_messages',
    );
    expect(dir.existsSync(), isTrue);

    final offenders = <String>[];
    final extra = RegExp(
      r'\$\{?(e|error|ex|exception|stackTrace)\b'
      r'|response\??\.(data|message)'
      r'|result\??\.message'
      r'|request\??\.(subject|message)(?!\.length)'
      r'|\bsubject\b(?!Length)'
      r'|\bmessage\b(?!Length)',
    );
    var files = 0;
    var logCallCount = 0;
    for (final f in dir.listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      files++;
      final source = f.readAsStringSync();
      if (rawLog.hasMatch(source)) offenders.add('${f.path}: raw log()');
      for (final p in ungatedPrints(source)) {
        offenders.add('${f.path}: ungated $p');
      }
      for (final call in logCalls(source)) {
        logCallCount++;
        if (sensitive.hasMatch(call) || extra.hasMatch(call)) {
          offenders.add('${f.path}: ${call.replaceAll(RegExp(r'\s+'), ' ')}');
        }
      }
    }
    expect(files, greaterThan(0));
    expect(logCallCount, greaterThan(0));
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}

class _FailingAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException(
      requestOptions: options,
      type: DioExceptionType.receiveTimeout,
      message: _serverMessage,
      error: '$_subject $_message',
    );
  }

  @override
  void close({bool force = false}) {}
}
