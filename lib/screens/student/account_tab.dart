import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/section_header.dart';
import '../../models/student.dart';

class StudentAccountTab extends StatelessWidget {
  final Student student;
  final Future<void> Function()? onSignOut;
  const StudentAccountTab({super.key, this.student = kMockStudent, this.onSignOut});

  @override
  Widget build(BuildContext context) {
    final initials = student.name
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => part[0])
        .take(2)
        .join();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pagePadding,
          AppSpacing.sm,
          AppSpacing.pagePadding,
          AppSpacing.xl,
        ),
        children: [
          ScreenHeader(title: 'Account'),
          SizedBox(height: AppSpacing.lg),
          _profileCard(student.name, student.department, initials),
          SizedBox(height: AppSpacing.lg),
          _institutionalRecords(context, student.rollNo, student.email, student.batch),
          SizedBox(height: AppSpacing.lg),
          Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: SectionHeader(title: 'Session'),
          ),
          _sessionCard(context),
          SizedBox(height: AppSpacing.lg),
          Center(
            child: Text('CREDIX • v2.4.1',
                style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ),
        ],
        ),
      ),
    );
  }

  Widget _profileCard(String name, String department, String initials) =>
      Container(
        padding: EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.darkMode
                ? [Color(0xFF204A38), Color(0xFF142B21)]
                : [Color(0xFF176B4B), Color(0xFF104B37)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Color(0xFF6DC99A).withValues(alpha: 0.42)),
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.16),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Column(children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.13),
                border: Border.all(
                  color: Color(0xFFB8E8C9).withValues(alpha: 0.75),
                  width: 3,
                ),
              ),
              child: Center(
                child: Text(initials,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800)),
              ),
            ),
            Positioned(
              right: -1,
              bottom: 1,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
              color: Color(0xFFF1C66D),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 2),
                ),
                child: Icon(Icons.check_rounded,
                    color: Color(0xFF173B2C), size: 17),
              ),
            ),
          ]),
          SizedBox(height: AppSpacing.md),
          Text(name,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4)),
          SizedBox(height: 4),
          Text(department,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Color(0xFFD5E9DE), fontSize: 13)),
          SizedBox(height: 14),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.13),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.15),
                ),
                borderRadius: BorderRadius.circular(999)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.verified_rounded,
                  color: Color(0xFFF1C66D), size: 15),
              SizedBox(width: 7),
              Text('Academic Good Standing',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ]),
          ),
        ]),
      );

  Widget _institutionalRecords(
      BuildContext context, String roll, String email, String batch) {
    return Container(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.whiteBorder),
        boxShadow: [
          BoxShadow(
              color: Color(0x090B1720), blurRadius: 15, offset: Offset(0, 7)),
        ],
      ),
      child: Column(children: [
        Row(children: [
          Expanded(
            child: Text('Institutional records',
                style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    letterSpacing: 0.5,
                    fontWeight: FontWeight.w800)),
          ),
        ]),
        _recordRow(
          icon: Icons.tag_rounded,
          label: 'Roll Number',
          value: roll,
          trailing: IconButton(
            tooltip: 'Copy roll number',
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Roll number copied (Mock).')),
            ),
            icon: Icon(Icons.copy_rounded, size: 17),
          ),
        ),
        SizedBox(height: 5),
        _recordRow(
          icon: Icons.alternate_email_rounded,
          label: 'College Email',
          value: email,
          trailing: Container(
            padding: EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(999)),
            child: Text('Verified',
                style: TextStyle(
                    color: AppColors.autoApprovedFg,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ),
        ),
        SizedBox(height: 5),
        Row(children: [
          Expanded(
              child: _miniRecord(Icons.calendar_today_outlined,
                  'Academic Batch', batch)),
          SizedBox(width: 6),
          Expanded(
              child: _miniRecord(
                  Icons.school_outlined, 'Enrolled Term', 'Semester 7')),
        ]),
      ]),
    );
  }

  Widget _recordRow({
    required IconData icon,
    required String label,
    required String value,
    required Widget trailing,
  }) =>
      Container(
        padding: EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
            color: AppColors.surfaceVariant.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, color: AppColors.autoApprovedFg, size: 19),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  Text(value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                ]),
          ),
          trailing,
        ]),
      );

  Widget _miniRecord(IconData icon, String label, String value) => Container(
        padding: EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: AppColors.surfaceVariant.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: AppColors.textSecondary, size: 14),
            SizedBox(width: 5),
            Expanded(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ),
          ]),
          SizedBox(height: 6),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700)),
        ]),
      );

  Widget _sessionCard(BuildContext context) => Container(
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.whiteBorder),
        ),
        child: Column(children: [
          Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.devices_outlined,
                  color: AppColors.textPrimary, size: 21),
            ),
            SizedBox(width: 9),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Current Device',
                        style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                    Text('Active Mobile Session • iOS Client',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 12)),
                  ]),
            ),
            Icon(Icons.circle, color: AppColors.accent, size: 10),
          ]),
          SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: TextButton.icon(
              onPressed: onSignOut ?? () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Sign out is unavailable in this preview.')),
              ),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.dangerSoft,
                foregroundColor: AppColors.danger,
                shape: StadiumBorder(),
              ),
              icon: Icon(Icons.logout_rounded, size: 17),
              label: Expanded(
                  child: Text('Logout',
                      style: TextStyle(fontWeight: FontWeight.w700))),
              iconAlignment: IconAlignment.start,
            ),
          ),
        ]),
      );
}
