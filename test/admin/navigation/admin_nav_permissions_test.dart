import 'package:flutter_test/flutter_test.dart';
import 'package:maribel_wellness_centre_application/admin/navigation/admin_nav_permissions.dart';
import 'package:maribel_wellness_centre_application/admin/navigation/admin_side_drawer.dart';

/// Old fallback set (null / unknown roles): every item except Pending Requests
/// and Monthly List.
Set<AdminDrawerItem> _fallbackItems() => AdminDrawerItem.values
    .where(
      (item) =>
          item != AdminDrawerItem.pendingRequests &&
          item != AdminDrawerItem.monthlyList,
    )
    .toSet();

/// Dashboard and the whole Reports group: hidden from Admin (PM 2026-12-03).
const _adminHidden = <AdminDrawerItem>{
  AdminDrawerItem.dashboard,
  AdminDrawerItem.reports,
  AdminDrawerItem.staffReport,
  AdminDrawerItem.expectedVsActual,
  AdminDrawerItem.refundTermination,
  AdminDrawerItem.investorStatement,
};

Set<AdminDrawerItem> _adminItems() =>
    _fallbackItems().difference(_adminHidden);

List<String> _labels(String? role) =>
    AdminSideDrawer.destinationsForRole(role).map((d) => d.label).toList();

const _allRoleSamples = <String?>[
  'Admin',
  'SuperAdmin',
  'MarketingManager',
  'FinancialManager',
  null,
  'Investor',
  'Unknown',
];

void main() {
  group('allowedDrawerItems', () {
    test(
      'U1 SuperAdmin gets every item, incl. Pending Requests and Monthly List',
      () {
        final items = AdminNavPermissions.allowedDrawerItems('SuperAdmin');
        expect(items, AdminDrawerItem.values.toSet());
        expect(items, contains(AdminDrawerItem.pendingRequests));
        expect(items, contains(AdminDrawerItem.monthlyList));
        // everything SuperAdmin could open before this change is still open
        expect(items.containsAll(_fallbackItems()), isTrue);
      },
    );

    test('U2 FinancialManager gets only Monthly List', () {
      expect(AdminNavPermissions.allowedDrawerItems('FinancialManager'), {
        AdminDrawerItem.monthlyList,
      });
    });

    test('U3 MarketingManager gets only Pending Requests', () {
      expect(AdminNavPermissions.allowedDrawerItems('MarketingManager'), {
        AdminDrawerItem.pendingRequests,
      });
    });

    test('T1 Admin gets the old fallback minus Dashboard and all Reports', () {
      final items = AdminNavPermissions.allowedDrawerItems('Admin');
      expect(items, _adminItems());
      expect(items, {
        AdminDrawerItem.investors,
        AdminDrawerItem.fundingPayments,
        AdminDrawerItem.workProgress,
        AdminDrawerItem.manageUsers,
        AdminDrawerItem.duePayments,
        AdminDrawerItem.settings,
      });
      expect(items, isNot(contains(AdminDrawerItem.pendingRequests)));
      expect(items, isNot(contains(AdminDrawerItem.monthlyList)));
    });

    test('T2 null and unknown roles keep the old fallback unchanged', () {
      for (final role in <String?>[null, 'Unknown', 'Investor', '']) {
        final items = AdminNavPermissions.allowedDrawerItems(role);
        expect(items, _fallbackItems(), reason: '$role');
        expect(items, contains(AdminDrawerItem.dashboard), reason: '$role');
        expect(items, contains(AdminDrawerItem.reports), reason: '$role');
        expect(items, isNot(contains(AdminDrawerItem.pendingRequests)));
        expect(items, isNot(contains(AdminDrawerItem.monthlyList)));
      }
    });

    test('T4 Admin casing and space variants behave as Admin', () {
      for (final role in ['admin', 'ADMIN', ' Admin ', 'Admin ', '  admin']) {
        expect(
          AdminNavPermissions.allowedDrawerItems(role),
          _adminItems(),
          reason: '"$role"',
        );
      }
    });
  });

  group('T6 Admin cannot open Dashboard or any report', () {
    test('canOpen is false for the six hidden items, true for the rest', () {
      for (final item in _adminHidden) {
        expect(
          AdminNavPermissions.canOpen(item, 'Admin'),
          isFalse,
          reason: '$item',
        );
      }
      for (final item in _adminItems()) {
        expect(
          AdminNavPermissions.canOpen(item, 'Admin'),
          isTrue,
          reason: '$item',
        );
      }
    });

    test('roles that had these items before still have them', () {
      for (final role in <String?>['SuperAdmin', null, 'Unknown']) {
        for (final item in _adminHidden) {
          expect(
            AdminNavPermissions.canOpen(item, role),
            isTrue,
            reason: '$role / $item',
          );
        }
      }
      for (final role in ['MarketingManager', 'FinancialManager']) {
        for (final item in _adminHidden) {
          expect(
            AdminNavPermissions.canOpen(item, role),
            isFalse,
            reason: '$role / $item',
          );
        }
      }
    });
  });

  group('Pending Requests permissions', () {
    test(
      'U5 canAccessPendingRequests: MarketingManager and SuperAdmin only',
      () {
        for (final role in <String?>['MarketingManager', 'SuperAdmin']) {
          expect(
            AdminNavPermissions.canAccessPendingRequests(role),
            isTrue,
            reason: '$role',
          );
        }
        for (final role in <String?>[
          'Admin',
          'FinancialManager',
          null,
          'Investor',
          'Unknown',
        ]) {
          expect(
            AdminNavPermissions.canAccessPendingRequests(role),
            isFalse,
            reason: '$role',
          );
        }
      },
    );

    test('T7 canReviewPendingRequests: MarketingManager and SuperAdmin', () {
      for (final role in <String?>['MarketingManager', 'SuperAdmin']) {
        expect(
          AdminNavPermissions.canReviewPendingRequests(role),
          isTrue,
          reason: '$role',
        );
      }
      for (final role in <String?>[
        'Admin',
        'FinancialManager',
        null,
        'Investor',
        'Unknown',
      ]) {
        expect(
          AdminNavPermissions.canReviewPendingRequests(role),
          isFalse,
          reason: '$role',
        );
      }
    });
  });

  group('Monthly List permissions', () {
    test('U7 canAccessMonthlyList: FinancialManager and SuperAdmin only', () {
      for (final role in <String?>['FinancialManager', 'SuperAdmin']) {
        expect(
          AdminNavPermissions.canAccessMonthlyList(role),
          isTrue,
          reason: '$role',
        );
      }
      for (final role in <String?>[
        'Admin',
        'MarketingManager',
        null,
        'Investor',
        'Unknown',
      ]) {
        expect(
          AdminNavPermissions.canAccessMonthlyList(role),
          isFalse,
          reason: '$role',
        );
      }
    });

    test('T8 canModifyMonthlyList: FinancialManager and SuperAdmin', () {
      for (final role in <String?>['FinancialManager', 'SuperAdmin']) {
        expect(
          AdminNavPermissions.canModifyMonthlyList(role),
          isTrue,
          reason: '$role',
        );
      }
      for (final role in <String?>[
        'Admin',
        'MarketingManager',
        null,
        'Investor',
        'Unknown',
      ]) {
        expect(
          AdminNavPermissions.canModifyMonthlyList(role),
          isFalse,
          reason: '$role',
        );
      }
    });

    test('T9 access flags match the permission matrix for every role', () {
      const expectPending = {
        'Admin': false,
        'SuperAdmin': true,
        'MarketingManager': true,
        'FinancialManager': false,
        'Investor': false,
        'Unknown': false,
      };
      const expectMonthly = {
        'Admin': false,
        'SuperAdmin': true,
        'MarketingManager': false,
        'FinancialManager': true,
        'Investor': false,
        'Unknown': false,
      };
      for (final role in expectPending.keys) {
        expect(
          AdminNavPermissions.canAccessPendingRequests(role),
          expectPending[role],
          reason: role,
        );
        expect(
          AdminNavPermissions.canAccessMonthlyList(role),
          expectMonthly[role],
          reason: role,
        );
      }
      expect(AdminNavPermissions.canAccessPendingRequests(null), isFalse);
      expect(AdminNavPermissions.canAccessMonthlyList(null), isFalse);
    });
  });

  group('Role normalisation', () {
    test('U8 casing and spaces behave like SuperAdmin', () {
      expect(AdminNavPermissions.isSuperAdmin('SuperAdmin'), isTrue);
      expect(AdminNavPermissions.isSuperAdmin('Admin'), isFalse);
      expect(AdminNavPermissions.isSuperAdmin(null), isFalse);
      for (final role in ['superadmin', 'Super Admin', ' SuperAdmin ']) {
        expect(AdminNavPermissions.isSuperAdmin(role), isTrue, reason: role);
        expect(
          AdminNavPermissions.allowedDrawerItems(role),
          AdminNavPermissions.allowedDrawerItems('SuperAdmin'),
          reason: role,
        );
        expect(
          AdminNavPermissions.canAccessPendingRequests(role),
          isTrue,
          reason: role,
        );
        expect(
          AdminNavPermissions.canReviewPendingRequests(role),
          isTrue,
          reason: role,
        );
        expect(
          AdminNavPermissions.canAccessMonthlyList(role),
          isTrue,
          reason: role,
        );
        expect(
          AdminNavPermissions.canModifyMonthlyList(role),
          isTrue,
          reason: role,
        );
        expect(
          AdminNavPermissions.defaultDrawerItem(role),
          AdminDrawerItem.dashboard,
          reason: role,
        );
      }
      expect(
        AdminNavPermissions.defaultDrawerItem('SuperAdmin'),
        AdminDrawerItem.dashboard,
      );
    });

    test('T21 isAdmin is exact normalised equality with Admin', () {
      for (final role in ['Admin', 'admin', 'ADMIN', ' Admin ', 'Admin ']) {
        expect(AdminNavPermissions.isAdmin(role), isTrue, reason: '"$role"');
      }
      for (final role in <String?>[
        'SuperAdmin',
        'Super Admin',
        'superadmin',
        'Marketing Manager',
        'MarketingManager',
        'FinancialManager',
        'Investor',
        'Unknown',
        'Administrator',
        '',
        null,
      ]) {
        expect(AdminNavPermissions.isAdmin(role), isFalse, reason: '$role');
      }
      // A SuperAdmin written with a space must never get the Admin set.
      expect(
        AdminNavPermissions.allowedDrawerItems('Super Admin'),
        AdminDrawerItem.values.toSet(),
      );
      expect(
        AdminNavPermissions.allowedDrawerItems(' admin '),
        _adminItems(),
      );
    });

    test('T22 default drawer item per role', () {
      expect(
        AdminNavPermissions.defaultDrawerItem('MarketingManager'),
        AdminDrawerItem.pendingRequests,
      );
      expect(
        AdminNavPermissions.defaultDrawerItem('FinancialManager'),
        AdminDrawerItem.monthlyList,
      );
      for (final role in <String?>['SuperAdmin', null, 'Unknown', 'Investor']) {
        expect(
          AdminNavPermissions.defaultDrawerItem(role),
          AdminDrawerItem.dashboard,
          reason: '$role',
        );
      }
    });

    test('T5 Admin lands on Investors, which Admin can open', () {
      expect(
        AdminNavPermissions.defaultDrawerItem('Admin'),
        AdminDrawerItem.investors,
      );
      expect(
        AdminNavPermissions.canOpen(AdminDrawerItem.investors, 'Admin'),
        isTrue,
      );
    });

    test('default item is always an item the role can open', () {
      for (final role in _allRoleSamples) {
        expect(
          AdminNavPermissions.canOpen(
            AdminNavPermissions.defaultDrawerItem(role),
            role,
          ),
          isTrue,
          reason: '$role',
        );
      }
    });
  });

  group('AdminSideDrawer.destinationsForRole', () {
    test('U10 SuperAdmin sees Pending Requests and Monthly List', () {
      final labels = _labels('SuperAdmin');
      expect(labels, contains('Pending Requests'));
      expect(labels, contains('Monthly List'));
    });

    test('T10 Admin has no Dashboard, no Reports, no Pending/Monthly', () {
      final labels = _labels('Admin');
      expect(labels, isNot(contains('Dashboard')));
      expect(labels, isNot(contains('Reports')));
      expect(labels, isNot(contains('Pending Requests')));
      expect(labels, isNot(contains('Monthly List')));
      expect(
        labels,
        containsAll([
          'Investors',
          'Payments',
          'Work Progress',
          'Investor Management',
          'Settings',
        ]),
      );
      // No report child leaks out of the group either.
      final childLabels = AdminSideDrawer.destinationsForRole(
        'Admin',
      ).expand((d) => d.children).map((c) => c.label).toList();
      expect(childLabels, ['Manage Users', 'Due Payments']);
    });

    test('T11 SuperAdmin and null keep Dashboard and the Reports group', () {
      for (final role in <String?>['SuperAdmin', null]) {
        final labels = _labels(role);
        expect(labels, contains('Dashboard'), reason: '$role');
        expect(labels, contains('Reports'), reason: '$role');
        final reports = AdminSideDrawer.destinationsForRole(
          role,
        ).firstWhere((d) => d.label == 'Reports');
        expect(reports.children, hasLength(5), reason: '$role');
      }
    });

    test('U10 managers keep a single item', () {
      expect(_labels('FinancialManager'), ['Monthly List']);
      expect(_labels('MarketingManager'), ['Pending Requests']);
    });
  });
}
