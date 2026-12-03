import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maribel_wellness_centre_application/admin/dashboard/dashboard_screen.dart';
import 'package:maribel_wellness_centre_application/admin/funding&payments/repository/funding_payments_repository.dart';
import 'package:maribel_wellness_centre_application/admin/investors/cubit/investors_cubit.dart';
import 'package:maribel_wellness_centre_application/admin/investors/repository/investors_repository.dart';
import 'package:maribel_wellness_centre_application/admin/monthly_payment_list/screen/monthly_payments_list_screen.dart';
import 'package:maribel_wellness_centre_application/admin/navigation/admin_main_screen.dart';
import 'package:maribel_wellness_centre_application/admin/navigation/admin_side_drawer.dart';
import 'package:maribel_wellness_centre_application/admin/pending_requests/screens/pending_requests/pending_requests_screen.dart';
import 'package:maribel_wellness_centre_application/admin/reports/expected_vs_actual/expected_vs_actual_screen.dart';
import 'package:maribel_wellness_centre_application/admin/reports/investor_statement/investor_statement_screen.dart';
import 'package:maribel_wellness_centre_application/admin/reports/refund_termination/refund_termination_screen.dart';
import 'package:maribel_wellness_centre_application/admin/reports/screens/reports_screen.dart';
import 'package:maribel_wellness_centre_application/admin/reports/staff_report/staff_report_screen.dart';
import 'package:maribel_wellness_centre_application/core/constants/api_endpoints.dart';
import 'package:maribel_wellness_centre_application/core/network/service_locator.dart';

import '../role_wiring_fakes.dart';

/// The Admin shell (T15, T16, T24): `AdminMainScreen` pumped as Admin with an
/// offline catch-all Dio. No server, API or database is contacted.
void main() {
  late RouteAdapter adapter;

  setUp(() async {
    await registerStorageWithRole('Admin');
    adapter = RouteAdapter();
    final dio = fakeDio(adapter);
    getIt.registerSingleton<Dio>(dio);
    getIt.registerSingleton<InvestorsRepository>(InvestorsRepository(dio: dio));
    getIt.registerSingleton<InvestorPaymentRepository>(
      InvestorPaymentRepository(dio: dio),
    );
    getIt.registerFactory<InvestorsCubit>(
      () => InvestorsCubit(repository: getIt<InvestorsRepository>()),
    );
  });

  tearDown(() => getIt.reset());

  Future<void> pumpShell(WidgetTester tester) async {
    await pumpAdminWidget(
      tester,
      const AdminMainScreen(),
      size: const Size(1600, 1000),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  IndexedStack stack(WidgetTester tester) =>
      tester.widget<IndexedStack>(find.byType(IndexedStack).first);

  void notify(WidgetTester tester, AdminDrawerItem item) {
    final context = tester.element(find.byType(IndexedStack).first);
    AdminNavigateNotification(item).dispatch(context);
  }

  const hiddenItems = [
    AdminDrawerItem.dashboard,
    AdminDrawerItem.reports,
    AdminDrawerItem.staffReport,
    AdminDrawerItem.expectedVsActual,
    AdminDrawerItem.refundTermination,
    AdminDrawerItem.investorStatement,
  ];

  testWidgets('T15 Admin opens on Investors, not Dashboard', (tester) async {
    await pumpShell(tester);

    expect(stack(tester).index, AdminDrawerItem.investors.index);
    expect(find.text('Dashboard'), findsNothing);
    expect(find.text('Reports'), findsNothing);
    expect(find.text('Investors'), findsWidgets);
    await disposeTree(tester);
  });

  testWidgets('T24 hidden screens are never built, so no fetch runs', (
    tester,
  ) async {
    await pumpShell(tester);

    expect(find.byType(AdminHomeScreen), findsNothing);
    expect(find.byType(AdminReportsScreen), findsNothing);
    expect(find.byType(StaffReportScreen), findsNothing);
    expect(find.byType(ExpectedVsActualScreen), findsNothing);
    expect(find.byType(RefundTerminationScreen), findsNothing);
    expect(find.byType(InvestorStatementScreen), findsNothing);
    // Admin still has no Pending Requests / Monthly List.
    expect(find.byType(PendingRequestsScreen), findsNothing);
    expect(find.byType(MonthlyPaymentListScreen), findsNothing);

    final hiddenEndpoints = [
      ApiEndpoints.getDashboard,
      ApiEndpoints.getStaffReport,
      ApiEndpoints.reportCollectionAging,
      ApiEndpoints.reportExpectedVsActual,
      ApiEndpoints.reportRefundTermination,
      ApiEndpoints.monthlyPaymentList,
      ApiEndpoints.getPaymentRequests,
    ];
    // The allowed Investors screen fetches on open, so the list is not empty
    // and the loop below cannot pass vacuously.
    expect(adapter.requested, isNotEmpty);
    expect(
      adapter.requested.any((p) => p.contains('/Investor')),
      isTrue,
      reason: '${adapter.requested}',
    );
    for (final path in adapter.requested) {
      expect(hiddenEndpoints, isNot(contains(path)), reason: path);
      expect(path, isNot(contains('/Report/')), reason: path);
    }
    await disposeTree(tester);
  });

  testWidgets('T16 navigation to Dashboard/Reports is ignored for Admin', (
    tester,
  ) async {
    await pumpShell(tester);
    final requestsBefore = adapter.requested.length;

    for (final item in hiddenItems) {
      notify(tester, item);
      await tester.pump();
      expect(
        stack(tester).index,
        AdminDrawerItem.investors.index,
        reason: '$item',
      );
    }
    expect(find.byType(AdminHomeScreen), findsNothing);
    expect(find.byType(AdminReportsScreen), findsNothing);
    expect(adapter.requested.length, requestsBefore);
    await disposeTree(tester);
  });

  testWidgets('T16 control: an allowed item is still honoured', (tester) async {
    await pumpShell(tester);

    notify(tester, AdminDrawerItem.settings);
    await tester.pump();
    expect(stack(tester).index, AdminDrawerItem.settings.index);

    // Pending Requests / Monthly List stay closed for Admin too.
    notify(tester, AdminDrawerItem.pendingRequests);
    await tester.pump();
    notify(tester, AdminDrawerItem.monthlyList);
    await tester.pump();
    expect(stack(tester).index, AdminDrawerItem.settings.index);
    await disposeTree(tester);
  });
}
