import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:maribel_wellness_centre_application/core/utils/app_log.dart';
import 'package:sizer/sizer.dart';
import 'package:toastification/toastification.dart';

const String announcementPath = '/api/Announcement/SendToInvestors';

/// Dio adapter that answers from [handler] and records each request.
class AnnouncementFakeAdapter implements HttpClientAdapter {
  AnnouncementFakeAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  /// When set, responses wait until it completes (to observe the sending state).
  Completer<void>? gate;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    await gate?.future;
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(Object body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> summaryJson() => {
  'activeInvestors': 10,
  'emailsSent': 8,
  'emailsFailed': 1,
  'emailsSkipped': 1,
  'inAppNotificationsSaved': 9,
  'pushDevicesAttempted': 7,
  'pushDevicesSucceeded': 6,
  'investorsWithNotificationFailure': 2,
  'investorsWithIncompletePush': 3,
};

Map<String, dynamic> okEnvelope({
  String message = 'Announcement sent to investors.',
  Object? data,
  bool includeData = true,
}) {
  return {
    'status': true,
    'message': message,
    'code': 200,
    if (includeData) 'data': data ?? summaryJson(),
  };
}

Dio fakeDio(AnnouncementFakeAdapter adapter) {
  return Dio(
      BaseOptions(
        baseUrl: 'https://example.test',
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
      ),
    )
    ..httpClientAdapter = adapter;
}

/// Registers [dio] as the get_it Dio (resets get_it first and on teardown).
Future<void> registerDio(Dio dio) async {
  final getIt = GetIt.instance;
  await getIt.reset();
  getIt.registerSingleton<Dio>(dio);
  addTearDown(getIt.reset);
}

Widget sizerApp(Widget child) {
  return Sizer(
    builder: (context, orientation, screenType) =>
        MaterialApp(home: Scaffold(body: child)),
  );
}

void setViewSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Dismisses toasts and lets their timers finish.
Future<void> settleToasts(WidgetTester tester) async {
  toastification.dismissAll(delayForAnimation: false);
  await tester.pump(const Duration(seconds: 4));
  await tester.pump(const Duration(seconds: 1));
}

/// Captures appLog output for the duration of a test.
class LogCapture {
  LogCapture() {
    appLogEnabledOverride = true;
    appLogSinkOverride =
        (message, {name, error, stackTrace}) => lines.add(message);
  }

  final List<String> lines = [];

  void dispose() {
    appLogEnabledOverride = null;
    appLogSinkOverride = null;
  }
}
