import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maribel_wellness_centre_application/admin/navigation/admin_side_drawer.dart';
import 'package:maribel_wellness_centre_application/core/network/service_locator.dart';
import 'package:maribel_wellness_centre_application/core/storage/local_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sizer/sizer.dart';

import '../../core/fakes.dart';

Future<void> _pump(WidgetTester tester, Widget home) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(1400, 900);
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

Widget _drawer({bool collapsed = false}) => AdminSideDrawer(
  selectedItem: AdminDrawerItem.dashboard,
  onItemSelected: (_) {},
  onLogout: () {},
  collapsed: collapsed,
  animate: false,
);

Widget _drawerWithLabel(String? label, {bool collapsed = false}) =>
    AdminSideDrawer(
      selectedItem: AdminDrawerItem.dashboard,
      onItemSelected: (_) {},
      onLogout: () {},
      collapsed: collapsed,
      animate: false,
      environmentLabel: label,
    );

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = await LocalStorage.init(secureStorage: FakeSecureStorage());
    await storage.setUserRole('Admin');
    await getIt.reset();
    getIt.registerSingleton<LocalStorage>(storage);
  });

  tearDown(() => getIt.reset());

  testWidgets('T1: expanded drawer shows Maribel Dummy', (tester) async {
    await _pump(
      tester,
      _drawerWithLabel(environmentLabelFor(kDummyBaseUrl)),
    );
    expect(find.text('Maribel Dummy'), findsOneWidget);
  });

  testWidgets('T2: expanded drawer shows Maribel Live', (tester) async {
    await _pump(tester, _drawerWithLabel(environmentLabelFor(kLiveBaseUrl)));
    expect(find.text('Maribel Live'), findsOneWidget);
  });

  testWidgets('T3: collapsed drawer shows no label, logo tooltip kept', (
    tester,
  ) async {
    await _pump(
      tester,
      _drawerWithLabel(environmentLabelFor(kDummyBaseUrl), collapsed: true),
    );
    expect(find.text('Maribel Dummy'), findsNothing);
    expect(find.text('Maribel Live'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) => w is Tooltip && w.message == 'Maribel Wellness Centre',
      ),
      findsOneWidget,
    );
  });

  testWidgets('T6: explicit null label shows no environment text', (
    tester,
  ) async {
    await _pump(tester, _drawerWithLabel(null));
    expect(find.text('Maribel Live'), findsNothing);
    expect(find.text('Maribel Dummy'), findsNothing);
  });

  testWidgets('T8: label sits directly under the logo, above the nav list', (
    tester,
  ) async {
    // Dashboard is the first tile for SuperAdmin only (Admin lost it).
    await getIt<LocalStorage>().setUserRole('SuperAdmin');
    await _pump(tester, _drawerWithLabel('Maribel Dummy'));

    final logo = find.byWidgetPredicate(
      (w) => w is Image && w.height == 55,
    );
    expect(logo, findsOneWidget);

    final logoBottom = tester.getBottomLeft(logo).dy;
    final labelTop = tester.getTopLeft(find.text('Maribel Dummy')).dy;
    final firstTileTop = tester.getTopLeft(find.text('Dashboard')).dy;

    expect(labelTop, greaterThanOrEqualTo(logoBottom));
    expect(labelTop, lessThan(firstTileTop));
  });

  testWidgets('T9: omitted parameter defaults to kEnvironmentLabel', (
    tester,
  ) async {
    await _pump(tester, _drawer());
    expect(kEnvironmentLabel, 'Maribel Dummy');
    expect(find.text(kEnvironmentLabel!), findsOneWidget);
  });
}
