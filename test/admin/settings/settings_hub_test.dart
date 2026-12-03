import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:maribel_wellness_centre_application/admin/investors/repository/investors_repository.dart';
import 'package:maribel_wellness_centre_application/admin/settings/screens/settings/settings_screen.dart';
import 'package:maribel_wellness_centre_application/core/storage/local_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/fakes.dart';
import 'custom_messages/custom_messages_test_helpers.dart';

late AnnouncementFakeAdapter _adapter;

Future<void> _pumpHub(WidgetTester tester) async {
  setViewSize(tester, const Size(1400, 900));
  SharedPreferences.setMockInitialValues({});
  final storage = await LocalStorage.init(secureStorage: FakeSecureStorage());
  _adapter = AnnouncementFakeAdapter(
    (_) => jsonBody({'status': true, 'message': 'ok', 'code': 200, 'data': []}),
  );
  final dio = fakeDio(_adapter);
  final getIt = GetIt.instance;
  await getIt.reset();
  getIt.registerSingleton<LocalStorage>(storage);
  getIt.registerSingleton<Dio>(dio);
  getIt.registerSingleton<InvestorsRepository>(InvestorsRepository(dio: dio));
  addTearDown(getIt.reset);

  await tester.pumpWidget(sizerApp(const AdminSettingsScreen()));
  await tester.pump();
}

/// The hub defers tree swaps (frame callback + zero-duration timer).
Future<void> _navigate(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 400));
}

final _hubMarker = find.text('Account & Access');

Future<void> _openAndReturn(
  WidgetTester tester,
  String card,
  Finder opened,
) async {
  await tester.tap(find.text(card));
  await _navigate(tester);
  expect(_hubMarker, findsNothing, reason: '$card should replace the hub');
  expect(opened, findsWidgets, reason: '$card screen content');

  final back = find.text('Back to Settings');
  expect(back, findsWidgets);
  await tester.ensureVisible(back.first);
  await tester.tap(back.first);
  await _navigate(tester);
  expect(_hubMarker, findsOneWidget, reason: 'back from $card');
  expect(tester.takeException(), isNull, reason: card);
  await settleToasts(tester);
}

void main() {
  testWidgets('T28: hub shows the Custom Messages card', (tester) async {
    await _pumpHub(tester);
    expect(find.text('Custom Messages'), findsOneWidget);
    expect(
      find.text('Send an announcement to all active investors'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.campaign_rounded), findsOneWidget);
  });

  testWidgets('T29: tapping the card opens the screen; Back returns', (
    tester,
  ) async {
    await _pumpHub(tester);
    await _openAndReturn(
      tester,
      'Custom Messages',
      find.text('Send Announcement'),
    );
    expect(_adapter.requests, isEmpty, reason: 'opening sends nothing');
  });

  final regression = <String, Finder>{
    'Create Project': find.text('Create Project'),
    'Add Staff and Allocation': find.text('Add Staff and Allocation'),
    'Add New Admin & Manager': find.text('Add New Admin'),
    'User Complaints': find.text('User Complaints'),
    'Investor Rating': find.text('Investor Rating'),
  };

  for (final entry in regression.entries) {
    testWidgets('T30/T42: ${entry.key} still opens and returns', (
      tester,
    ) async {
      await _pumpHub(tester);
      await tester.tap(find.text(entry.key));
      await _navigate(tester);
      expect(_hubMarker, findsNothing);
      expect(find.text('Back to Settings'), findsWidgets);

      final back = find.text('Back to Settings').first;
      await tester.ensureVisible(back);
      await tester.tap(back);
      await _navigate(tester);
      expect(_hubMarker, findsOneWidget);
      expect(tester.takeException(), isNull);
      await settleToasts(tester);
    });
  }

  testWidgets('T42: all options in sequence, then Custom Messages again', (
    tester,
  ) async {
    await _pumpHub(tester);
    for (final card in [
      'Create Project',
      'Add Staff and Allocation',
      'Add New Admin & Manager',
      'User Complaints',
      'Investor Rating',
      'Custom Messages',
      'Create Project',
    ]) {
      await tester.tap(find.text(card));
      await _navigate(tester);
      expect(_hubMarker, findsNothing, reason: card);
      final back = find.text('Back to Settings').first;
      await tester.ensureVisible(back);
      await tester.tap(back);
      await _navigate(tester);
      expect(_hubMarker, findsOneWidget, reason: 'back from $card');
      await settleToasts(tester);
    }
    expect(tester.takeException(), isNull);
  });
}
