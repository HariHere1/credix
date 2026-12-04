import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/certificate.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../widgets/section_header.dart';
import '../../widgets/info_row.dart';
import '../../widgets/faq_tile.dart';
import '../../widgets/screen_header.dart';
import '../auth/login_screen.dart';

class AdvisorAccountTab extends StatelessWidget {
  const AdvisorAccountTab({super.key});

  @override
  Widget build(BuildContext context) {
    final a = kMockAdvisor;
    final flagged = getFlaggedCertificates().length;
    final reviewed = kMockCertificates
        .where((c) => c.status == CertificateStatus.reviewed)
        .length;
    final students = kMockStudents.length;

    return Scaffold(
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(AppSpacing.pagePadding,
            AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
                title: 'Advisor', eyebrow: 'PROFILE & SETTINGS'),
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
            SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(child: _stat(flagged, 'In queue')),
                SizedBox(width: AppSpacing.cardGap),
                Expanded(child: _stat(reviewed, 'Reviewed')),
                SizedBox(width: AppSpacing.cardGap),
                Expanded(child: _stat(students, 'Students')),
              ],
            ),
            SizedBox(height: AppSpacing.xl),
            SectionHeader(title: 'Profile'),
            SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  children: [
                    InfoRow(label: 'Department', value: a.department),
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
                  _row(context, Icons.info_outline, 'App version 1.0.0'),
                  Divider(color: AppColors.divider, height: 1),
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: AppThemeController.mode,
                    builder: (context, mode, _) => SwitchListTile.adaptive(
                      value: mode == ThemeMode.dark,
                      onChanged: AppThemeController.setDarkMode,
                      secondary: Icon(
                        mode == ThemeMode.dark
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_outlined,
                        color: AppColors.accent,
                      ),
                      title: Text('Dark mode'),
                      subtitle: Text('Use a darker palette in low light.'),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: AppSpacing.xl),
            TextButton(
              onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => LoginScreen()),
                (route) => false,
              ),
              child: Text('Logout',
                  style: TextStyle(
                      color: AppColors.danger, fontWeight: FontWeight.w600)),
            ),
            SizedBox(height: AppSpacing.xl),
            FaqSection(),
          ],
        ),
      ),
    );
  }

  Widget _stat(int value, String label) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$value',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.w500)),
            SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                    color: AppColors.textSecondary, fontSize: 12)),
          ],
        ),
      ),
    );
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
