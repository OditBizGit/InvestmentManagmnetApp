import 'package:maribel_wellness_centre_application/admin/navigation/admin_side_drawer.dart';

/// Role → admin sidebar visibility. Local until backend permissions arrive.
///
/// - MarketingManager: Pending Requests only (can review requests).
/// - FinancialManager: Monthly List only (can approve/reject payments).
/// - SuperAdmin: every item, explicitly, and the same review/modify actions as
///   MarketingManager (Pending Requests) and FinancialManager (Monthly List).
/// - Admin: Investors, Payments, Work Progress, Manage Users, Due Payments and
///   Settings. No Dashboard, no Reports group, no Pending Requests, no Monthly
///   List.
/// - Unknown/null roles: every item except Pending Requests and Monthly List.
///
/// The API is the real guard; these rules only decide what the UI shows.
class AdminNavPermissions {
  AdminNavPermissions._();

  static const String adminRole = 'Admin';
  static const String superAdminRole = 'SuperAdmin';
  static const String financialManagerRole = 'FinancialManager';
  static const String marketingManagerRole = 'MarketingManager';

  /// Roles that may sign in on the admin web login screen.
  static const List<String> adminWebLoginRoles = [
    adminRole,
    superAdminRole,
    financialManagerRole,
    marketingManagerRole,
  ];

  /// Display labels for the admin web login role dropdown.
  static const List<String> adminWebLoginRoleLabels = [
    'Admin',
    'Super Admin',
    'Financial Manager',
    'Marketing Manager',
  ];

  /// Maps a web-login dropdown label to the API `userRole` value.
  static String apiRoleForWebLoginLabel(String label) {
    switch (label.trim().toLowerCase()) {
      case 'super admin':
        return superAdminRole;
      case 'financial manager':
        return financialManagerRole;
      case 'marketing manager':
        return marketingManagerRole;
      case 'admin':
      default:
        return adminRole;
    }
  }

  /// Lowercase, no spaces — matches API values and display labels.
  static String normalizeRole(String? role) =>
      role?.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '') ?? '';

  static bool canAccessAdminWebLogin(String? role) {
    final normalized = normalizeRole(role);
    return adminWebLoginRoles
        .map(normalizeRole)
        .any((allowed) => allowed == normalized);
  }

  static bool isAdmin(String? role) =>
      normalizeRole(role) == normalizeRole(adminRole);

  static bool isMarketingManager(String? role) =>
      normalizeRole(role) == normalizeRole(marketingManagerRole);

  static bool isFinancialManager(String? role) =>
      normalizeRole(role) == normalizeRole(financialManagerRole);

  static bool isSuperAdmin(String? role) =>
      normalizeRole(role) == normalizeRole(superAdminRole);

  /// Fallback set for unknown/null roles, and the base set the Admin set is
  /// derived from (Admin then subtracts [_adminHiddenItems]).
  static Set<AdminDrawerItem> _allExceptPendingRequestsAndMonthlyList() {
    return AdminDrawerItem.values
        .where(
          (item) =>
              item != AdminDrawerItem.pendingRequests &&
              item != AdminDrawerItem.monthlyList,
        )
        .toSet();
  }

  /// Dashboard and the whole Reports group: not available to Admin.
  static const Set<AdminDrawerItem> _adminHiddenItems = {
    AdminDrawerItem.dashboard,
    AdminDrawerItem.reports,
    AdminDrawerItem.staffReport,
    AdminDrawerItem.expectedVsActual,
    AdminDrawerItem.refundTermination,
    AdminDrawerItem.investorStatement,
  };

  /// Drawer items the role may open. Logout is always available outside this set.
  static Set<AdminDrawerItem> allowedDrawerItems(String? role) {
    if (isMarketingManager(role)) {
      return {AdminDrawerItem.pendingRequests};
    }
    if (isFinancialManager(role)) {
      return {AdminDrawerItem.monthlyList};
    }
    if (isSuperAdmin(role)) {
      // Explicit, not via the fallback helper: a later fallback change must not
      // widen or shrink SuperAdmin.
      return AdminDrawerItem.values.toSet();
    }
    if (isAdmin(role)) {
      return _allExceptPendingRequestsAndMonthlyList()
          .difference(_adminHiddenItems);
    }
    return _allExceptPendingRequestsAndMonthlyList();
  }

  /// Landing item: Dashboard when the role may open it, else the first allowed
  /// item (Investors for Admin).
  static AdminDrawerItem defaultDrawerItem(String? role) {
    if (isMarketingManager(role)) {
      return AdminDrawerItem.pendingRequests;
    }
    if (isFinancialManager(role)) {
      return AdminDrawerItem.monthlyList;
    }
    if (canOpen(AdminDrawerItem.dashboard, role)) {
      return AdminDrawerItem.dashboard;
    }
    return AdminDrawerItem.values.firstWhere((item) => canOpen(item, role));
  }

  static bool canOpen(AdminDrawerItem item, String? role) =>
      allowedDrawerItems(role).contains(item);

  /// May open Pending Requests (MarketingManager, SuperAdmin).
  static bool canAccessPendingRequests(String? role) =>
      isMarketingManager(role) || isSuperAdmin(role);

  /// May accept/reject payment and block requests (MarketingManager,
  /// SuperAdmin).
  static bool canReviewPendingRequests(String? role) =>
      isMarketingManager(role) || isSuperAdmin(role);

  /// May open Monthly List (FinancialManager, SuperAdmin).
  static bool canAccessMonthlyList(String? role) =>
      canOpen(AdminDrawerItem.monthlyList, role);

  /// May approve/reject monthly payments (FinancialManager, SuperAdmin).
  static bool canModifyMonthlyList(String? role) =>
      isFinancialManager(role) || isSuperAdmin(role);
}
