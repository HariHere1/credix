import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/advisor.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/section_header.dart';
import '../../widgets/info_row.dart';
import '../../widgets/faq_tile.dart';
import '../../widgets/screen_header.dart';

class AdvisorAccountTab extends StatelessWidget {
  const AdvisorAccountTab({super.key, this.onSignOut, this.advisor = kMockAdvisor, this.isLive = false});

  final Future<void> Function()? onSignOut;
  final Advisor advisor;
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final a = advisor;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(AppSpacing.pagePadding,
            AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(title: 'Account', eyebrow: 'PROFILE & SETTINGS'),
            Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Column(children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.accentSoft,
                  child: Text(
                    a.name
                        .replaceAll('Dr. ', '')
                        .split(' ')
                        .map((e) => e[0])
                        .take(2)
                        .join(),
                    style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 22,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.name,
                          style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w600)),
                      SizedBox(height: 2),
                      Text(a.email,
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
            Divider(color: AppColors.divider),
            InfoRow(label: 'Students assigned', value: isLive ? 'Current roster' : '${kMockStudents.length}'),
            Divider(color: AppColors.divider),
            InfoRow(label: 'Batch', value: isLive ? 'See assigned roster' : '2021-2025'),
                ]),
              ),
            ),
            SizedBox(height: AppSpacing.xl),
            SectionHeader(title: 'Profile'),
            SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  children: [
                    InfoRow(label: 'Department', value: a.department.isEmpty ? 'Not provided' : a.department),
                    Divider(color: AppColors.divider),
                    InfoRow(label: 'Role', value: 'Faculty Advisor'),
                  ],
                ),
              ),
            ),
            SizedBox(height: AppSpacing.xl),
            SectionHeader(title: 'Settings'),
            SizedBox(height: AppSpacing.md),
            Card(
              child: Column(
                children: [
                  _row(context, Icons.lock_outline, 'Change password'),
                  Divider(color: AppColors.divider, height: 1),
                  _row(context, Icons.help_outline, 'Help'),
                  Divider(color: AppColors.divider, height: 1),
                  ListTile(
                    leading: Icon(Icons.info_outline, size: 20, color: AppColors.textSecondary),
                    title: Text('App version 1.0.0', style: TextStyle(color: AppColors.textPrimary, fontSize: 14)),
                  ),
                ],
              ),
            ),
            SizedBox(height: AppSpacing.xl),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => _confirmLogout(context),
                icon: Icon(Icons.logout_rounded),
                label: Text('Logout'),
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: BorderSide(color: AppColors.statusFlaggedBorder)),
              ),
            ),
            SizedBox(height: AppSpacing.xl),
            FaqSection(advisor: true),
          ],
        ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Log out?'),
        content: Text('You will return to the sign-in screen.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text('Log out')),
        ],
      ),
    );
    if (shouldLogout == true && context.mounted) {
      if (onSignOut != null) {
        await onSignOut!();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign out is unavailable in this preview.')),
        );
      }
    }
  }

  Widget _row(BuildContext context, IconData icon, String label) {
    return ListTile(
      leading: Icon(icon, size: 20, color: AppColors.textSecondary),
      title: Text(label,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 14)),
      trailing:
          Icon(Icons.chevron_right, size: 18, color: AppColors.textDisabled),
      onTap: () => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$label (mock)'))),
    );
  }
}
