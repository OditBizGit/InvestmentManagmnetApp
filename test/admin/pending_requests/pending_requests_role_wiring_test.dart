import 'package:flutter_test/flutter_test.dart';
import 'package:maribel_wellness_centre_application/admin/funding&payments/repository/funding_payments_repository.dart';
import 'package:maribel_wellness_centre_application/admin/pending_requests/screens/pending_requests/pending_requests_screen.dart';
import 'package:maribel_wellness_centre_application/core/constants/api_endpoints.dart';
import 'package:maribel_wellness_centre_application/core/network/service_locator.dart';
import 'package:dio/dio.dart';

import '../role_wiring_fakes.dart';

const _paymentRequest = {
  'requestId': 7,
  'userId': 3,
  'investorCode': 'INV-1',
  'fullName': 'Jane Doe',
  'email': 'jane@example.com',
  'phoneNumber': '9999',
  'paidAmount': 1000,
  'paymentMethod': 'Cash',
  'status': 'Pending',
};

const _blockRequest = {
  'requestId': 11,
  'userId': 5,
  'investorCode': 'INV-5',
  'fullName': 'Terminated Person',
  'email': 'term@example.com',
  'phoneNumber': '8888',
  'isActive': true,
  'status': 'Pending',
  'remarks': 'closing account',
  'requestedByName': 'Staff One',
};

/// Role -> flag wiring of [PendingRequestsScreen] with an offline Dio.
void main() {
  late RouteAdapter adapter;

  Future<void> setUpRole(String? role) async {
    await registerStorageWithRole(role);
    adapter = RouteAdapter({
      ApiEndpoints.getPaymentRequests: {
        'status': true,
        'message': 'ok',
        'data': [_paymentRequest],
      },
      ApiEndpoints.getBlockRequests: {
        'status': true,
        'message': 'ok',
        'data': [_blockRequest],
      },
    });
    getIt.registerSingleton<Dio>(fakeDio(adapter));
    getIt.registerSingleton<InvestorPaymentRepository>(
      FakeInvestorPaymentRepository(),
    );
  }

  Future<void> pumpScreen(WidgetTester tester) async {
    await pumpAdminWidget(tester, const PendingRequestsScreen(isActive: true));
    await tester.pumpAndSettle();
  }

  tearDown(() => getIt.reset());

  testWidgets('T12/T23 SuperAdmin gets review actions incl. Terminated tab', (
    tester,
  ) async {
    await setUpRole('SuperAdmin');
    await pumpScreen(tester);

    // Not view-only: review wording, no "View ..." wording.
    expect(
      find.text('Review and approve investor payment requests'),
      findsOneWidget,
    );
    expect(find.text('View investor payment requests'), findsNothing);
    expect(find.text('Review request'), findsOneWidget);
    expect(find.text('View request'), findsNothing);

    // Review screen shows Approve / Reject for the pending request.
    await tester.tap(find.text('Review request'));
    await tester.pumpAndSettle();
    expect(find.text('Approve'), findsOneWidget);
    expect(find.text('Reject'), findsOneWidget);
    await disposeTree(tester);
  });

  testWidgets('T12/T23 SuperAdmin sees Approve/Reject on Terminated tab', (
    tester,
  ) async {
    await setUpRole('SuperAdmin');
    await pumpScreen(tester);

    await tester.tap(find.text('Terminated Investor'));
    await tester.pumpAndSettle();

    expect(find.text('Terminated Person'), findsOneWidget);
    expect(find.text('Approve'), findsOneWidget);
    expect(find.text('Reject'), findsOneWidget);
    expect(adapter.requested, contains(ApiEndpoints.getBlockRequests));
    await disposeTree(tester);
  });

  testWidgets('T13 MarketingManager keeps the same review actions', (
    tester,
  ) async {
    await setUpRole('MarketingManager');
    await pumpScreen(tester);

    expect(find.text('Review request'), findsOneWidget);
    await tester.tap(find.text('Terminated Investor'));
    await tester.pumpAndSettle();
    expect(find.text('Approve'), findsOneWidget);
    expect(find.text('Reject'), findsOneWidget);
    await disposeTree(tester);
  });

  for (final role in <String?>['Admin', 'FinancialManager', null, 'Investor']) {
    testWidgets('T13/T23 role $role is denied and fetches nothing', (
      tester,
    ) async {
      await setUpRole(role);
      await pumpScreen(tester);

      expect(find.text('Access restricted'), findsOneWidget);
      expect(
        find.text('Pending Requests is not available for your account role.'),
        findsOneWidget,
      );
      expect(find.text('Review request'), findsNothing);
      expect(find.text('View request'), findsNothing);
      expect(adapter.requested, isEmpty);
      await disposeTree(tester);
    });
  }
}
