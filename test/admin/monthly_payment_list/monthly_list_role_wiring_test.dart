import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maribel_wellness_centre_application/admin/monthly_payment_list/screen/monthly_payments_list_screen.dart';
import 'package:maribel_wellness_centre_application/core/constants/api_endpoints.dart';
import 'package:maribel_wellness_centre_application/core/network/service_locator.dart';

import '../role_wiring_fakes.dart';

const _list = {
  'status': true,
  'message': 'ok',
  'data': {
    'totalPayments': 1,
    'totalAmount': 1000,
    'transactions': [
      {
        'transactionId': 41,
        'investorId': 1,
        'userId': 3,
        'investorName': 'Jane Doe',
        'investorCode': 'INV-1',
        'mobileNumber': '9999',
        'staffName': 'Asha',
        'paymentMethod': 'Cash',
        'paidAmount': 1000,
        'paymentDate': '2026-12-02T00:00:00',
        'entryNo': 1,
        'receiptNumber': 1,
        'paymentStatus': 'Pending',
      },
    ],
  },
};

/// Role -> flag wiring of [MonthlyPaymentListScreen] with an offline Dio.
void main() {
  late RouteAdapter adapter;

  Future<void> setUpRole(String? role) async {
    await registerStorageWithRole(role);
    adapter = RouteAdapter({
      ApiEndpoints.monthlyPaymentList: _list,
      ApiEndpoints.acceptOrRejectPaymentStatus: {
        'status': true,
        'message': 'Payment approved',
        'data': null,
      },
    });
    getIt.registerSingleton<Dio>(fakeDio(adapter));
  }

  Future<void> pumpScreen(WidgetTester tester) async {
    await pumpAdminWidget(
      tester,
      const MonthlyPaymentListScreen(isActive: true),
    );
    await tester.pumpAndSettle();
  }

  tearDown(() => getIt.reset());

  for (final role in ['SuperAdmin', 'FinancialManager']) {
    testWidgets('T14/T23 $role can modify: actions shown and Approve All runs', (
      tester,
    ) async {
      await setUpRole(role);
      await pumpScreen(tester);

      expect(find.text('Jane Doe'), findsOneWidget);
      expect(find.text('Approve All'), findsOneWidget);
      expect(find.text('Actions'), findsOneWidget);
      expect(find.byTooltip('Approve'), findsOneWidget);
      expect(find.byTooltip('Reject'), findsOneWidget);
      expect(find.byType(Checkbox), findsWidgets);

      // The handler runs: it opens the confirm dialog (it returns early when
      // the table is read-only).
      await tester.tap(find.text('Approve All'));
      await tester.pumpAndSettle();
      expect(find.text('Approve all payments?'), findsOneWidget);
      expect(
        find.text('Approve 1 pending payment in the current list?'),
        findsOneWidget,
      );

      // Confirm: the batch approve is sent to the review endpoint.
      await tester.tap(find.text('Approve All').last);
      await tester.pumpAndSettle();
      expect(
        adapter.requested,
        contains(ApiEndpoints.acceptOrRejectPaymentStatus),
      );
      // Let the success toast time out before the test ends.
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(seconds: 1));
      await disposeTree(tester);
    });
  }

  for (final role in <String?>[
    'Admin',
    'MarketingManager',
    null,
    'Investor',
  ]) {
    testWidgets('T14/T23 role $role is denied and fetches nothing', (
      tester,
    ) async {
      await setUpRole(role);
      await pumpScreen(tester);

      expect(find.text('Access restricted'), findsOneWidget);
      expect(
        find.text('Monthly List is not available for your account role.'),
        findsOneWidget,
      );
      expect(find.text('Approve All'), findsNothing);
      expect(adapter.requested, isEmpty);
      await disposeTree(tester);
    });
  }
}
