import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../models/certificate.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/circular_progress_gauge.dart';
import '../../widgets/screen_header.dart';
import '../../models/student.dart';

class PointsTab extends StatelessWidget {
  final Student student;
  const PointsTab({super.key, this.student = kMockStudent});

  @override
  Widget build(BuildContext context) {
    final studentId = student.id;
    final pointsByGroup = <ActivityGroup, int>{
      ActivityGroup.groupI: getGroupPoints(studentId, ActivityGroup.groupI),
      ActivityGroup.groupII: getGroupPoints(studentId, ActivityGroup.groupII),
      ActivityGroup.groupIII: getGroupPoints(studentId, ActivityGroup.groupIII),
    };
    final total = pointsByGroup.values.fold<int>(0, (sum, value) => sum + value);
    final certificates = getStudentCertificates(studentId);
    final approved = certificates
        .where((certificate) =>
            certificate.status == CertificateStatus.autoApproved ||
            certificate.status == CertificateStatus.reviewed)
        .toList()
      ..sort((a, b) => b.uploadDate.compareTo(a.uploadDate));
    final flagged = certificates
        .where((certificate) =>
            certificate.status == CertificateStatus.flagged ||
            certificate.status == CertificateStatus.rejected)
        .length;

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pagePadding,
          AppSpacing.sm,
          AppSpacing.pagePadding,
          AppSpacing.xl,
        ),
        children: [
          ScreenHeader(title: 'Points'),
          SizedBox(height: AppSpacing.sm),
          _pointsHero(total),
          SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Icon(Icons.pie_chart_outline_rounded,
                  color: AppColors.autoApprovedFg, size: 20),
              SizedBox(width: 7),
              Expanded(
                child: Text('Points by group',
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3)),
              ),
              Text('40 Max / Group',
                  style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          SizedBox(height: AppSpacing.md),
          _groupCard(
            group: 'GROUP I',
            title: 'Technical & Professional Development',
            points: pointsByGroup[ActivityGroup.groupI]!,
            icon: Icons.terminal_rounded,
            iconColor: AppColors.autoApprovedFg,
            iconBackground: AppColors.accentSoft,
            detail: 'Hackathons, technical training and presentations.',
            chips: ['Hackathons', 'Paper Presentation', 'Bootcamps'],
          ),
          SizedBox(height: AppSpacing.md),
          _groupCard(
            group: 'GROUP II',
            title: 'Sports, Cultural & NSS',
            points: pointsByGroup[ActivityGroup.groupII]!,
            icon: Icons.sports_martial_arts_rounded,
            iconColor: AppColors.groupII,
            iconBackground: AppColors.surfaceVariant,
            detail: flagged > 0
                ? '$flagged flagged submission pending revision'
                : 'Sports, arts, volunteering and service activities.',
            flagged: flagged > 0,
          ),
          SizedBox(height: AppSpacing.md),
          _groupCard(
            group: 'GROUP III',
            title: 'Leadership, Clubs & Social Impact',
            points: pointsByGroup[ActivityGroup.groupIII]!,
            icon: Icons.groups_rounded,
            iconColor: AppColors.groupIII,
            iconBackground: AppColors.surfaceVariant,
            detail: 'Student council, tech fests, outreach and green campus initiatives.',
          ),
          SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text('Recent activity credits',
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3)),
              ),
              Text('${approved.length} Verified',
                  style: TextStyle(
                      color: AppColors.autoApprovedFg,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          SizedBox(height: AppSpacing.md),
          if (approved.isEmpty)
            _EmptyCreditsCard()
          else
            ...approved.map((certificate) => Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _creditCard(context, certificate),
                )),
          SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 54,
            child: ElevatedButton.icon(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content:
                        Text('Points summary PDF is not connected in this prototype.')),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.onAccent,
                shape: StadiumBorder(),
              ),
              icon: Icon(Icons.download_rounded, color: AppColors.onAccent),
              label: Text('Download Points Summary Report (PDF)',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pointsHero(int total) {
    const maximum = 120;
    final remaining = (maximum - total).clamp(0, maximum);
    final percent = ((total / maximum) * 100).round().clamp(0, 100);
    return Container(
      padding: EdgeInsets.all(AppSpacing.lg + 2),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF176B4B), Color(0xFF104B37)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Color(0xFF2B8060)),
        boxShadow: [
          BoxShadow(
              color: Color(0x090B1720), blurRadius: 18, offset: Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL POINTS EARNED',
                      style: TextStyle(
                        color: Color(0xFFD5E9DE),
                        fontSize: 12,
                        letterSpacing: 0.7,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 9),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$total',
                          style: TextStyle(
                            fontFamily: 'DMSans',
                            color: Colors.white,
                            fontSize: 50,
                            height: 0.98,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.5,
                          ),
                        ),
                        SizedBox(width: 7),
                        Padding(
                          padding: EdgeInsets.only(bottom: 4),
                          child: Text(
                            'of 120 pts',
                            style: TextStyle(
                              color: Color(0xFFD5E9DE),
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 7),
                    Text(
                      '$percent% of your 120-point requirement',
                      style: TextStyle(
                        color: Color(0xFFD5E9DE),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              CircularProgressGauge(
                value: total < 0
                    ? 0
                    : total > maximum
                        ? maximum
                        : total,
                max: maximum,
                size: 94,
                primary: Color(0xFF8DE0B0),
                secondary: Color(0xFF397A62),
                labelColor: Colors.white,
                secondaryTextColor: Color(0xFFD5E9DE),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: Color(0xFF286D53),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Color(0xFF43836B)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.hourglass_bottom_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                SizedBox(width: 9),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$remaining points remaining',
                          softWrap: true,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            height: 1.25,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Degree target',
                          style: TextStyle(
                            color: Color(0xFFBCEBD0),
                            fontSize: 11,
                            height: 1.2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _groupCard({
    required String group,
    required String title,
    required int points,
    required IconData icon,
    required Color iconColor,
    required Color iconBackground,
    required String detail,
    List<String> chips = const [],
    bool flagged = false,
  }) {
    final progress = (points / 40).clamp(0.0, 1.0);
    return Container(
      padding: EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.whiteBorder),
        boxShadow: [
          BoxShadow(
              color: Color(0x080B1720), blurRadius: 14, offset: Offset(0, 6)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: iconBackground, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(group,
                      style: TextStyle(
                          color: iconColor,
                          fontSize: 11,
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w700)),
                  SizedBox(height: 2),
                  Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600)),
                ]),
          ),
          Text('$points',
              style: TextStyle(
                  color: points == 0 ? AppColors.textSecondary : AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          Padding(
            padding: EdgeInsets.only(top: 3, left: 3),
            child: Text('/ 40 pts',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ),
        ]),
        SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              color: AppColors.accent,
              backgroundColor: AppColors.surfaceVariant),
        ),
        if (chips.isNotEmpty) ...[
          SizedBox(height: 11),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: chips.map((chip) {
              final value = chip == 'Hackathons' ? points : 0;
              return Container(
                padding:
                    EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(999)),
                child: Text('$chip: $value pts',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 11)),
              );
            }).toList(),
          ),
        ] else ...[
          SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: flagged ? AppColors.dangerSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(children: [
              if (flagged) ...[
                Icon(Icons.error_outline, color: AppColors.danger, size: 16),
                SizedBox(width: 6),
              ],
              Expanded(
                child: Text(detail,
                    style: TextStyle(
                        color: flagged
                            ? AppColors.danger
                            : AppColors.textSecondary,
                        fontSize: 12)),
              ),
            ]),
          ),
        ],
      ]),
    );
  }

  Widget _creditCard(BuildContext context, Certificate certificate) {
    final groupName = switch (certificate.group) {
      ActivityGroup.groupI => 'Group I',
      ActivityGroup.groupII => 'Group II',
      ActivityGroup.groupIII => 'Group III',
    };
    return Container(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.whiteBorder),
      ),
      child: Column(children: [
        Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(12)),
            child: Icon(_activityIcon(certificate.activityType),
                color: AppColors.onAccent, size: 21),
          ),
          SizedBox(width: 9),
          Expanded(
            child: Text(certificate.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700)),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(999)),
            child: Text('+${certificate.pointsAwarded} Pts',
                style: TextStyle(
                    color: AppColors.onAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ),
        ]),
        SizedBox(height: 8),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 4,
          children: [
          Icon(Icons.calendar_today_outlined,
              color: AppColors.textSecondary, size: 14),
          SizedBox(width: 6),
          Text(_formatDate(certificate.uploadDate),
              style: TextStyle(
                  color: AppColors.textSecondary, fontSize: 12)),
          SizedBox(width: 7),
          Text('Ãƒâ€šÃ‚Â·', style: TextStyle(color: AppColors.accent)),
          SizedBox(width: 7),
          Text(groupName,
              style: TextStyle(
                  color: AppColors.textSecondary, fontSize: 12)),
        ]),
        SizedBox(height: 4),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Certificate viewer is a mock preview.')),
            ),
            style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            icon: Icon(Icons.visibility_outlined, size: 15),
            label: Text('View Certificate', style: TextStyle(fontSize: 11)),
          ),
        ),
      ]),
    );
  }

  IconData _activityIcon(String activity) {
    final value = activity.toLowerCase();
    if (value.contains('sport')) return Icons.emoji_events_outlined;
    if (value.contains('club')) return Icons.groups_2_outlined;
    return Icons.workspace_premium_outlined;
  }

  String _formatDate(String date) {
    final parts = date.split('-');
    if (parts.length != 3) return date;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final month = int.tryParse(parts[1]);
    if (month == null || month < 1 || month > 12) return date;
    return '${months[month - 1]} ${parts[2]}, ${parts[0]}';
  }
}

class _EmptyCreditsCard extends StatelessWidget {
  const _EmptyCreditsCard();

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Center(
          child: Text('Approved activity credits will appear here.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        ),
      );
}
