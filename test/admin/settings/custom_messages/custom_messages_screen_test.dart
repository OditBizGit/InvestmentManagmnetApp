import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/custom_messages/screen/custom_messages_screen.dart';

import 'custom_messages_test_helpers.dart';

const _subject = 'Quarterly update';
const _message = 'Dear investors,\nthe new report is ready.';

const _labels = [
  'Active Investors',
  'Emails Sent',
  'Emails Failed',
  'Emails Skipped',
  'In-App Notifications Saved',
  'Push Devices Attempted',
  'Push Devices Succeeded',
  'Investors With Notification Failure',
  'Investors With Incomplete Push',
];
const _values = ['10', '8', '1', '1', '9', '7', '6', '2', '3'];

final _sendButton = find.byKey(const ValueKey('custom_messages_send_button'));
final _subjectField = find.byType(TextFormField).at(0);
final _messageField = find.byType(TextFormField).at(1);
final _dialog = find.byType(Dialog);
final _dialogTitle = find.text('Send to all active investors?');
final _dialogSend = find.descendant(
  of: find.byType(Dialog),
  matching: find.widgetWithText(ElevatedButton, 'Send'),
);
final _dialogCancel = find.descendant(
  of: find.byType(Dialog),
  matching: find.widgetWithText(OutlinedButton, 'Cancel'),
);

late AnnouncementFakeAdapter _adapter;
int _backCalls = 0;

Future<void> _pumpScreen(
  WidgetTester tester, {
  ResponseBody Function(RequestOptions)? handler,
  Size size = const Size(1400, 900),
  HttpClientAdapter? rawAdapter,
}) async {
  setViewSize(tester, size);
  _adapter = AnnouncementFakeAdapter(handler ?? (_) => jsonBody(okEnvelope()));
  final dio = fakeDio(_adapter);
  if (rawAdapter != null) dio.httpClientAdapter = rawAdapter;
  await registerDio(dio);
  _backCalls = 0;
  await tester.pumpWidget(
    sizerApp(CustomMessagesScreen(onBack: () => _backCalls++)),
  );
  await tester.pump();
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _fill(WidgetTester tester) async {
  await tester.enterText(_subjectField, _subject);
  await tester.enterText(_messageField, _message);
}

Future<void> _tapSend(WidgetTester tester) async {
  await tester.ensureVisible(_sendButton);
  await tester.tap(_sendButton);
  await _settle(tester);
}

Future<void> _confirmSend(WidgetTester tester) async {
  await _fill(tester);
  await _tapSend(tester);
  await tester.tap(_dialogSend);
  await _settle(tester);
}

String _fieldText(Finder field) =>
    (field.evaluate().single.widget as TextFormField).controller!.text;

void main() {
  testWidgets('T15: empty form shows both errors, no dialog, no call', (
    tester,
  ) async {
    await _pumpScreen(tester);
    await _tapSend(tester);

    expect(find.text('Subject is required'), findsOneWidget);
    expect(find.text('Message is required'), findsOneWidget);
    expect(_dialog, findsNothing);
    expect(_adapter.requests, isEmpty);
    await settleToasts(tester);
  });

  testWidgets('T16: only subject filled shows the message error', (
    tester,
  ) async {
    await _pumpScreen(tester);
    await tester.enterText(_subjectField, _subject);
    await _tapSend(tester);

    expect(find.text('Subject is required'), findsNothing);
    expect(find.text('Message is required'), findsOneWidget);
    expect(_dialog, findsNothing);
    expect(_adapter.requests, isEmpty);
  });

  testWidgets('T17: whitespace-only message is rejected', (tester) async {
    await _pumpScreen(tester);
    await tester.enterText(_subjectField, _subject);
    await tester.enterText(_messageField, '   \n  ');
    await _tapSend(tester);

    expect(find.text('Message is required'), findsOneWidget);
    expect(_dialog, findsNothing);
    expect(_adapter.requests, isEmpty);
  });

  testWidgets('T18: valid form opens the confirmation dialog', (tester) async {
    await _pumpScreen(tester);
    await _fill(tester);
    await _tapSend(tester);

    expect(_dialogTitle, findsOneWidget);
    expect(_dialogCancel, findsOneWidget);
    expect(_dialogSend, findsOneWidget);
    expect(_adapter.requests, isEmpty);
  });

  testWidgets('T19: dialog Cancel sends nothing and keeps the text', (
    tester,
  ) async {
    await _pumpScreen(tester);
    await _fill(tester);
    await _tapSend(tester);
    await tester.tap(_dialogCancel);
    await _settle(tester);

    expect(_dialog, findsNothing);
    expect(_adapter.requests, isEmpty);
    expect(_fieldText(_subjectField), _subject);
    expect(_fieldText(_messageField), _message);
    // The button is enabled again after the dialog closes.
    expect(tester.widget<ElevatedButton>(_sendButton).onPressed, isNotNull);
  });

  testWidgets('T20: dialog Send makes exactly one API call with exact body', (
    tester,
  ) async {
    await _pumpScreen(tester);
    await _confirmSend(tester);

    expect(_adapter.requests, hasLength(1));
    expect(_adapter.requests.single.path, announcementPath);
    expect(_adapter.requests.single.data, {
      'subject': _subject,
      'message': _message,
    });
    await settleToasts(tester);
  });

  testWidgets(
    'T21: while pending shows spinner, disabled button, read-only fields, '
    'double tap keeps one call',
    (tester) async {
      await _pumpScreen(tester);
      _adapter.gate = Completer<void>();
      await _confirmSend(tester);

      expect(_adapter.requests, hasLength(1));
      expect(
        find.descendant(
          of: _sendButton,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(tester.widget<ElevatedButton>(_sendButton).onPressed, isNull);
      for (final f in [_subjectField, _messageField]) {
        final tf = tester.widget<TextField>(
          find.descendant(of: f, matching: find.byType(TextField)),
        );
        expect(tf.enabled, isFalse);
      }

      await tester.tap(_sendButton, warnIfMissed: false);
      await tester.tap(_sendButton, warnIfMissed: false);
      await _settle(tester);
      expect(_dialog, findsNothing);
      expect(_adapter.requests, hasLength(1));

      _adapter.gate!.complete();
      await _settle(tester);
      expect(_adapter.requests, hasLength(1));
      await settleToasts(tester);
    },
  );

  testWidgets('T22: success shows toast, nine rows in order, clears fields', (
    tester,
  ) async {
    await _pumpScreen(tester);
    await _confirmSend(tester);

    expect(find.text('Announcement sent to investors.'), findsOneWidget);
    expect(find.text('Sending Summary'), findsOneWidget);

    double lastTop = -1;
    for (var i = 0; i < _labels.length; i++) {
      final label = find.text(_labels[i]);
      expect(label, findsOneWidget, reason: _labels[i]);
      final top = tester.getTopLeft(label).dy;
      expect(top, greaterThan(lastTop), reason: 'order of ${_labels[i]}');
      lastTop = top;

      final value = find.byKey(ValueKey('summary_value_$i'));
      expect(value, findsOneWidget);
      expect((value.evaluate().single.widget as Text).data, _values[i]);
      expect(
        (tester.getCenter(value).dy - tester.getCenter(label).dy).abs(),
        lessThan(6),
        reason: 'value aligned with ${_labels[i]}',
      );
    }

    expect(_fieldText(_subjectField), isEmpty);
    expect(_fieldText(_messageField), isEmpty);
    // Cleared fields must not show validation errors.
    expect(find.text('Subject is required'), findsNothing);
    expect(find.text('Message is required'), findsNothing);
    await settleToasts(tester);
  });

  testWidgets('T23: failure shows error toast, no summary, keeps text, retry', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      handler: (_) => jsonBody({'status': false, 'message': 'Rejected by API'}),
    );
    await _confirmSend(tester);

    expect(find.text('Rejected by API'), findsOneWidget);
    expect(find.text('Sending Summary'), findsNothing);
    expect(_fieldText(_subjectField), _subject);
    expect(_fieldText(_messageField), _message);

    await settleToasts(tester);
    await _tapSend(tester);
    expect(_dialogTitle, findsOneWidget);
    await tester.tap(_dialogSend);
    await _settle(tester);
    expect(_adapter.requests, hasLength(2));
    await settleToasts(tester);
  });

  testWidgets('T24: a second send clears the previous summary', (tester) async {
    await _pumpScreen(tester);
    await _confirmSend(tester);
    await settleToasts(tester);
    expect(find.text('Sending Summary'), findsOneWidget);

    _adapter.gate = Completer<void>();
    await _confirmSend(tester);
    expect(find.text('Sending Summary'), findsNothing);
    expect(_adapter.requests, hasLength(2));

    _adapter.gate!.complete();
    await _settle(tester);
    expect(find.text('Sending Summary'), findsOneWidget);
    await settleToasts(tester);
  });

  testWidgets('T25: message field is multiline and accepts newlines', (
    tester,
  ) async {
    await _pumpScreen(tester);
    final tf = tester.widget<TextField>(
      find.descendant(of: _messageField, matching: find.byType(TextField)),
    );
    expect(tf.maxLines, greaterThan(1));
    expect(tf.minLines, greaterThan(1));
    expect(tf.keyboardType, TextInputType.multiline);

    await tester.enterText(_messageField, 'line one\nline two');
    expect(_fieldText(_messageField), contains('\n'));
  });

  for (final size in const [
    Size(1024, 768),
    Size(1400, 900),
    Size(900, 800),
    Size(400, 800),
  ]) {
    testWidgets('T26/T27: no overflow at ${size.width.toInt()} wide', (
      tester,
    ) async {
      await _pumpScreen(tester, size: size);
      expect(tester.takeException(), isNull);
      await _confirmSend(tester);
      await settleToasts(tester);
      expect(find.text('Sending Summary'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final formCard = find.text('Announcement Details');
      final summary = find.text('Sending Summary');
      if (size.width < 980) {
        // Stacked: summary below the form card.
        expect(
          tester.getTopLeft(summary).dy,
          greaterThan(tester.getBottomLeft(formCard).dy),
        );
      } else {
        // Side by side: summary to the right of the form card.
        expect(
          tester.getTopLeft(summary).dx,
          greaterThan(tester.getTopLeft(formCard).dx + 300),
        );
      }
    });
  }

  testWidgets('T35: success without data shows message and the note only', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      handler: (_) => jsonBody(okEnvelope(includeData: false)),
    );
    await _confirmSend(tester);

    expect(find.text('Announcement sent to investors.'), findsOneWidget);
    expect(find.text('Summary not returned by the server.'), findsOneWidget);
    expect(find.text('Sending Summary'), findsNothing);
    expect(find.text('Active Investors'), findsNothing);
    await settleToasts(tester);
  });

  testWidgets('T36: success without message toasts "Announcement sent."', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      handler: (_) => jsonBody(okEnvelope(message: '')),
    );
    await _confirmSend(tester);
    expect(find.text('Announcement sent.'), findsOneWidget);
    await settleToasts(tester);
  });

  testWidgets('T38: timeout keeps the text and shows the sending warning', (
    tester,
  ) async {
    await _pumpScreen(tester, rawAdapter: _TimeoutAdapter());

    await _confirmSend(tester);
    expect(
      find.text(
        'The announcement may still be sending. Check with the investors or '
        'the server before sending again.',
      ),
      findsOneWidget,
    );
    expect(_fieldText(_subjectField), _subject);
    expect(_fieldText(_messageField), _message);
    expect(find.text('Sending Summary'), findsNothing);
    await settleToasts(tester);
  });

  testWidgets('T39: fast double tap on Send -> one dialog; double tap on '
      'dialog Send -> one call', (tester) async {
    await _pumpScreen(tester);
    await _fill(tester);
    await tester.ensureVisible(_sendButton);
    await tester.tap(_sendButton);
    await tester.tap(_sendButton, warnIfMissed: false);
    await _settle(tester);
    expect(_dialogTitle, findsOneWidget);

    await tester.tap(_dialogSend);
    await tester.tap(_dialogSend, warnIfMissed: false);
    await _settle(tester);
    expect(_adapter.requests, hasLength(1));
    expect(tester.takeException(), isNull);
    await settleToasts(tester);
  });

  testWidgets('T40: dismissing the dialog by tapping outside is Cancel', (
    tester,
  ) async {
    await _pumpScreen(tester);
    await _fill(tester);
    await _tapSend(tester);
    expect(_dialogTitle, findsOneWidget);

    await tester.tapAt(const Offset(4, 4));
    await _settle(tester);

    expect(_dialog, findsNothing);
    expect(_adapter.requests, isEmpty);
    expect(_fieldText(_subjectField), _subject);
  });

  testWidgets('T41: Back to Settings is disabled while sending', (
    tester,
  ) async {
    await _pumpScreen(tester);
    _adapter.gate = Completer<void>();
    await _confirmSend(tester);

    await tester.tap(find.text('Back to Settings'), warnIfMissed: false);
    await _settle(tester);
    expect(_backCalls, 0);

    _adapter.gate!.complete();
    await _settle(tester);
    await settleToasts(tester);

    await tester.tap(find.text('Back to Settings'));
    await _settle(tester);
    expect(_backCalls, 1);
  });

  testWidgets('breadcrumb shows Settings > Custom Messages', (tester) async {
    await _pumpScreen(tester);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Custom Messages'), findsWidgets);
    expect(find.text('Send Announcement'), findsOneWidget);
  });

  testWidgets('T34: leaving the screen mid-request raises no exception', (
    tester,
  ) async {
    await _pumpScreen(tester);
    _adapter.gate = Completer<void>();
    await _confirmSend(tester);

    await tester.pumpWidget(sizerApp(const SizedBox()));
    _adapter.gate!.complete();
    await _settle(tester);
    expect(tester.takeException(), isNull);
    await settleToasts(tester);
  });
}

class _TimeoutAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException(
      requestOptions: options,
      type: DioExceptionType.receiveTimeout,
    );
  }

  @override
  void close({bool force = false}) {}
}
