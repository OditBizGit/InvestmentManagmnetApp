import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:maribel_wellness_centre_application/core/constants/app_colors.dart';
import 'package:maribel_wellness_centre_application/core/constants/image_constants.dart';
import 'package:sizer/sizer.dart';

enum SettingsOptionType {
  createProject,
  addStaffAndAllocation,
  addAdmin,
  adminSettings,
  userComplaints,
  investorRating,
  customMessages,
}

class SettingsOptionCards extends StatelessWidget {
  const SettingsOptionCards({
    super.key,
    required this.onOptionSelected,
  });

  final ValueChanged<SettingsOptionType> onOptionSelected;

  static const List<_OptionData> _options = [
    _OptionData(
      type: SettingsOptionType.createProject,
      title: 'Create Project',
      description: 'Add or update project details',
      icon: ImageConstants.profile,
      iconColor: Color(0xFF9B7EBF),
      iconBg: Color(0xFFF0EBF6),
    ),
    _OptionData(
      type: SettingsOptionType.addStaffAndAllocation,
      title: 'Add Staff and Allocation',
      description: 'Manage staff and view investor assignments',
      icon: ImageConstants.investors,
      iconColor: Color(0xFFE8A838),
      iconBg: Color(0xFFFFF4E0),
    ),
    _OptionData(
      type: SettingsOptionType.addAdmin,
      title: 'Add New Admin & Manager',
      description: 'Invite a new admin and manager with role-based access',
      icon: ImageConstants.username,
      iconColor: Color(0xFF2CB5A8),
      iconBg: Color(0xFFE6F7F5),
      usePersonAddIcon: true,
    ),
    // _OptionData(
    //   type: SettingsOptionType.adminSettings,
    //   title: 'Admin Settings',
    //   description: 'Assign which screens each staff member can use',
    //   icon: ImageConstants.updates,
    //   iconColor: Color(0xFF7C5EAE),
    //   iconBg: Color(0xFFF0EBF6),
    //   useAdminSettingsIcon: true,
    // ),
    _OptionData(
      type: SettingsOptionType.userComplaints,
      title: 'User Complaints',
      description: 'Review and respond to user feedback',
      icon: ImageConstants.notification,
      iconColor: Color(0xFF5B8DEF),
      iconBg: Color(0xFFEAF1FC),
    ),
    _OptionData(
      type: SettingsOptionType.investorRating,
      title: 'Investor Rating',
      description: 'Rate investors and manage Top Rated list',
      icon: ImageConstants.investors,
      iconColor: Color(0xFFE89A3C),
      iconBg: Color(0xFFFFF3E8),
      useStarIcon: true,
    ),
    _OptionData(
      type: SettingsOptionType.customMessages,
      title: 'Custom Messages',
      description: 'Send an announcement to all active investors',
      icon: ImageConstants.notification,
      iconColor: Color(0xFF5B8DEF),
      iconBg: Color(0xFFEAF1FC),
      useCampaignIcon: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < _options.length; i++) ...[
            _OptionTile(
              data: _options[i],
              onTap: () => onOptionSelected(_options[i].type),
              isFirst: i == 0,
              isLast: i == _options.length - 1,
            ),
            if (i < _options.length - 1)
              const Padding(
                padding: EdgeInsets.only(left: 78),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _OptionData {
  const _OptionData({
    required this.type,
    required this.title,
    required this.description,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    this.usePersonAddIcon = false,
    this.useAdminSettingsIcon = false,
    this.useStarIcon = false,
    this.useCampaignIcon = false,
  });

  final SettingsOptionType type;
  final String title;
  final String description;
  final String icon;
  final Color iconColor;
  final Color iconBg;
  final bool usePersonAddIcon;
  final bool useAdminSettingsIcon;
  final bool useStarIcon;
  final bool useCampaignIcon;
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.data,
    required this.onTap,
    required this.isFirst,
    required this.isLast,
  });

  final _OptionData data;
  final VoidCallback onTap;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(16) : Radius.zero,
      bottom: isLast ? const Radius.circular(16) : Radius.zero,
    );

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        hoverColor: AppColors.accent.withValues(alpha: 0.04),
        splashColor: AppColors.accent.withValues(alpha: 0.08),
        highlightColor: AppColors.accent.withValues(alpha: 0.04),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: data.iconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: data.usePersonAddIcon
                    ? Icon(
                        Icons.person_add_alt_1_rounded,
                        size: 22,
                        color: data.iconColor,
                      )
                    : data.useAdminSettingsIcon
                    ? Icon(
                        Icons.admin_panel_settings_rounded,
                        size: 22,
                        color: data.iconColor,
                      )
                    : data.useStarIcon
                    ? Icon(
                        Icons.star_rounded,
                        size: 22,
                        color: data.iconColor,
                      )
                    : data.useCampaignIcon
                    ? Icon(
                        Icons.campaign_rounded,
                        size: 22,
                        color: data.iconColor,
                      )
                    : SvgPicture.asset(
                        data.icon,
                        width: 22,
                        height: 22,
                        colorFilter: ColorFilter.mode(
                          data.iconColor,
                          BlendMode.srcIn,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.title,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      data.description,
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: AppColors.hint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
