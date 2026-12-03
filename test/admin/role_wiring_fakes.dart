import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maribel_wellness_centre_application/admin/funding&payments/repository/funding_payments_repository.dart';
import 'package:maribel_wellness_centre_application/core/network/service_locator.dart';
import 'package:maribel_wellness_centre_application/core/storage/local_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sizer/sizer.dart';

import '../core/fakes.dart';

/// Offline HTTP adapter: answers every request from [routes] (matched by path
/// suffix) or with an empty successful envelope. Nothing leaves the process.
class RouteAdapter implements HttpClientAdapter {
  RouteAdapter([this.routes = const {}]);

  final Map<String, Object> routes;

  /// Every request path seen, in order.
  final List<String> requested = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requested.add(options.path);
    Object body = const {'status': true, 'message': 'ok', 'data': []};
    for (final entry in routes.entries) {
      if (options.path.endsWith(entry.key)) body = entry.value;
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Dio on top of [RouteAdapter]; no interceptors, no base URL.
Dio fakeDio(RouteAdapter adapter) => Dio()..httpClientAdapter = adapter;

/// Throws for any call: screens under test must not reach the network here.
class FakeInvestorPaymentRepository extends InvestorPaymentRepository {
  FakeInvestorPaymentRepository() : super(dio: Dio());

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw Exception('InvestorPaymentRepository is not available in test');
}

/// Resets getIt and registers a LocalStorage whose stored role is [role].
Future<void> registerStorageWithRole(String? role) async {
  SharedPreferences.setMockInitialValues({});
  final storage = await LocalStorage.init(secureStorage: FakeSecureStorage());
  if (role != null) await storage.setUserRole(role);
  await getIt.reset();
  getIt.registerSingleton<LocalStorage>(storage);
}

/// Wide desktop view with sizer, as the admin app runs on web/desktop.
Future<void> pumpAdminWidget(
  WidgetTester tester,
  Widget home, {
  Size size = const Size(1400, 1000),
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    Sizer(
      builder: (context, orientation, screenType) =>
          MaterialApp(home: Scaffold(body: home)),
    ),
  );
  await tester.pump();
}

/// Disposes the widget tree so screen timers are cancelled before the test ends.
Future<void> disposeTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
}
