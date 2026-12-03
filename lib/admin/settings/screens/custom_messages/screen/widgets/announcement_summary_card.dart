import 'package:flutter/material.dart';
import 'package:maribel_wellness_centre_application/core/constants/app_colors.dart';
import 'package:sizer/sizer.dart';

import '../../model/announcement_model.dart';

/// Nine-row "Sending Summary" shown after a successful send.
class AnnouncementSummaryCard extends StatelessWidget {
  const AnnouncementSummaryCard({super.key, required this.summary});

  final AnnouncementSummary summary;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, int)>[
      ('Active Investors', summary.activeInvestors),
      ('Emails Sent', summary.emailsSent),
      ('Emails Failed', summary.emailsFailed),
      ('Emails Skipped', summary.emailsSkipped),
      ('In-App Notifications Saved', summary.inAppNotificationsSaved),
      ('Push Devices Attempted', summary.pushDevicesAttempted),
      ('Push Devices Succeeded', summary.pushDevicesSucceeded),
      (
        'Investors With Notification Failure',
        summary.investorsWithNotificationFailure,
      ),
      ('Investors With Incomplete Push', summary.investorsWithIncompletePush),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBg),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sending Summary',
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < rows.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      rows[i].$1,
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${rows[i].$2}',
                    key: ValueKey('summary_value_$i'),
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            if (i < rows.length - 1)
              const Divider(height: 1, thickness: 1, color: AppColors.border),
          ],
        ],
      ),
    );
  }
}

/// Shown instead of the summary when the server returned no usable `data`.
class AnnouncementSummaryUnavailableNote extends StatelessWidget {
  const AnnouncementSummaryUnavailableNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'Summary not returned by the server.',
      style: TextStyle(
        fontSize: 10.sp,
        fontWeight: FontWeight.w400,
        color: AppColors.textMuted,
      ),
    );
  }
}
