import 'package:flutter/material.dart';

import '../../backend/supabase_config.dart';
import '../../data/mock_data.dart';
import '../../models/certificate.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/circular_progress_gauge.dart';
import '../../widgets/screen_header.dart';
import '../../models/student.dart';
import '../../modules/claims/supabase_credix_repository.dart';

class PointsTab extends StatelessWidget {
  final Student student;
  const PointsTab({super.key, this.student = kMockStudent});

  @override
  Widget build(BuildContext context) {
    if (SupabaseConfig.isConfigured) {
      return _LivePointsTab(repository: SupabaseCredixRepository());
    }
    final studentId = student.id;
    final pointsByGroup = <ActivityGroup, int>{
      ActivityGroup.groupI: getGroupPoints(studentId, ActivityGroup.groupI),
      ActivityGroup.groupII: getGroupPoints(studentId, ActivityGroup.groupII),
      ActivityGroup.groupIII: getGroupPoints(studentId, ActivityGroup.groupIII),
    };
    final total =
        pointsByGroup.values.fold<int>(0, (sum, value) => sum + value);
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
            ScreenHeader(title: 'Points'),
            SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.circle, color: AppColors.autoApprovedFg, size: 8),
                  SizedBox(width: 7),
                  Text('Active Academic Cycle',
                      style: TextStyle(
                        color: AppColors.autoApprovedFg,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      )),
                ]),
              ),
            ),
            SizedBox(height: AppSpacing.sm),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                  child: Text('My Points',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 27,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                      ))),
              Text('KTU 2024 Regs',
                  style: TextStyle(
                    color: AppColors.autoApprovedFg,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  )),
            ]),
            SizedBox(height: 5),
            Text('${student.department} - ${student.batch}',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
            SizedBox(height: AppSpacing.lg),
            _pointsHero(total),
            SizedBox(height: AppSpacing.lg),
            Row(children: [
              Icon(Icons.pie_chart_outline_rounded,
                  color: AppColors.autoApprovedFg, size: 20),
              SizedBox(width: 7),
              Expanded(
                  child: Text('BREAKDOWN BY GROUP',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ))),
              Text('40 Max / Group',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  )),
            ]),
            SizedBox(height: AppSpacing.md),
            _groupCard(
              group: activityGroupLabel(ActivityGroup.groupI),
              title: 'Technical & Professional Development',
              points: pointsByGroup[ActivityGroup.groupI]!,
              icon: Icons.terminal_rounded,
              iconColor: AppColors.groupI,
              iconBackground: AppColors.groupI.withValues(alpha: 0.14),
              detail: 'Hackathons, technical training and presentations.',
              chips: ['Hackathons', 'Paper Presentation', 'Bootcamps'],
            ),
            SizedBox(height: AppSpacing.md),
            _groupCard(
              group: activityGroupLabel(ActivityGroup.groupII),
              title: 'Sports, Cultural & NSS',
              points: pointsByGroup[ActivityGroup.groupII]!,
              icon: Icons.sports_martial_arts_rounded,
              iconColor: AppColors.groupII,
              iconBackground: AppColors.groupII.withValues(alpha: 0.14),
              detail: flagged > 0
                  ? '$flagged flagged submission pending revision'
                  : 'Sports, arts, volunteering and service activities.',
              flagged: flagged > 0,
            ),
            SizedBox(height: AppSpacing.md),
            _groupCard(
              group: activityGroupLabel(ActivityGroup.groupIII),
              title: 'Leadership, Clubs & Social Impact',
              points: pointsByGroup[ActivityGroup.groupIII]!,
              icon: Icons.groups_rounded,
              iconColor: AppColors.groupIII,
              iconBackground: AppColors.groupIII.withValues(alpha: 0.17),
              detail:
                  'Student council, tech fests, outreach and green campus initiatives.',
            ),
            SizedBox(height: AppSpacing.lg),
            Row(children: [
              Expanded(
                  child: Text('RECENT ACTIVITY CREDITS',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ))),
              Text('${approved.length} Verified',
                  style: TextStyle(
                    color: AppColors.autoApprovedFg,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  )),
            ]),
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
                      content: Text(
                          'Points summary PDF is not connected in this prototype.')),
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
      ),
    );
  }

  Widget _pointsHero(int total, {int maximum = kTotalPointsRequirement}) {
    final safeMaximum = maximum > 0 ? maximum : 1;
    final remaining = (maximum - total).clamp(0, maximum);
    final percent =
        maximum == 0 ? 0 : ((total / maximum) * 100).round().clamp(0, 100);
    return Container(
      padding: EdgeInsets.all(AppSpacing.lg + 2),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.darkMode
              ? [AppColors.surfaceElevated, AppColors.surface]
              : [Color(0xFFFDFEFE), Color(0xFFF0FBF6)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.whiteBorder),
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
                        color: AppColors.textSecondary,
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
                            color: AppColors.textPrimary,
                            fontSize: 48,
                            height: 0.98,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.5,
                          ),
                        ),
                        SizedBox(width: 7),
                        Padding(
                          padding: EdgeInsets.only(bottom: 4),
                          child: Text(
                            'of $maximum pts',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 7),
                    Text(
                      '$percent% of your $maximum-point requirement',
                      style: TextStyle(
                        color: AppColors.textSecondary,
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
                max: safeMaximum,
                size: 94,
                secondary: AppColors.darkMode
                    ? AppColors.surfaceVariant
                    : Color(0xFFE7ECE9),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.darkMode
                  ? AppColors.surfaceVariant
                  : Colors.white.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Color(0xFFE8F1EC)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.hourglass_bottom_rounded,
                    color: AppColors.autoApprovedFg,
                    size: 18,
                  ),
                ),
                SizedBox(width: 9),
                Expanded(
                  child: Text('$remaining points remaining',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      )),
                ),
                Text('Degree target',
                    style: TextStyle(
                      color: AppColors.autoApprovedFg,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    )),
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
    int maxPoints = kPointsPerGroupCap,
  }) {
    final progress =
        maxPoints == 0 ? 0.0 : (points / maxPoints).clamp(0.0, 1.0);
    return Container(
      padding: EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.whiteBorder),
        boxShadow: [
          BoxShadow(
              color: Color(0x080B1720), blurRadius: 14, offset: Offset(0, 6))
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
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                  color: points == 0
                      ? AppColors.textSecondary
                      : AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          Padding(
            padding: EdgeInsets.only(top: 3, left: 3),
            child: Text('/ $maxPoints pts',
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
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
        Row(children: [
          Icon(Icons.calendar_today_outlined,
              color: AppColors.textSecondary, size: 14),
          SizedBox(width: 6),
          Text(_formatDate(certificate.uploadDate),
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          SizedBox(width: 7),
          Text('|', style: TextStyle(color: AppColors.accent)),
          SizedBox(width: 7),
          Expanded(
              child: Text(groupName,
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 12))),
          TextButton.icon(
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
        ]),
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

class _LivePointsTab extends StatefulWidget {
  const _LivePointsTab({required this.repository});
  final SupabaseCredixRepository repository;

  @override
  State<_LivePointsTab> createState() => _LivePointsTabState();
}

class _LivePointsTabState extends State<_LivePointsTab> {
  late Future<Map<String, dynamic>> _summary;

  @override
  void initState() {
    super.initState();
    _summary = widget.repository.studentPointsSummary();
  }

  Future<void> _reload() async {
    setState(() => _summary = widget.repository.studentPointsSummary());
    try {
      await _summary;
    } catch (_) {
      // The FutureBuilder shows the current error state.
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: FutureBuilder<Map<String, dynamic>>(
            future: _summary,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                    child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Could not load your points.'),
                    const SizedBox(height: 12),
                    FilledButton(
                        onPressed: _reload, child: const Text('Try again')),
                  ]),
                ));
              }
              final result = snapshot.data ?? const <String, dynamic>{};
              final total = (result['total_points'] as num?)?.toInt() ?? 0;
              final totalCap = (result['total_cap'] as num?)?.toInt() ?? 0;
              final groups = (result['groups'] as List<dynamic>?) ?? const [];
              final history = (result['history'] as List<dynamic>?) ?? const [];
              final cycle = result['cycle'] as Map<String, dynamic>?;
              final approvedHistory = history.where((value) {
                final status =
                    (Map<String, dynamic>.from(value as Map)['status']
                                as String? ??
                            '')
                        .toLowerCase();
                return status == 'approved' ||
                    status == 'auto_approved' ||
                    status == 'reviewed';
              }).toList();
              final approvedCount = approvedHistory.length;
              final cycleName = cycle?['name'] as String?;
              final startsOn = cycle?['starts_on'] as String? ?? '';
              final endsOn = cycle?['ends_on'] as String? ?? '';
              final cycleDates = cycle == null ? null : '$startsOn - $endsOn';

              return RefreshIndicator(
                onRefresh: _reload,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(AppSpacing.pagePadding,
                      AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.xl),
                  children: [
                    ScreenHeader(title: 'Points'),
                    SizedBox(height: AppSpacing.md),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.circle,
                              color: cycle == null
                                  ? AppColors.textSecondary
                                  : AppColors.autoApprovedFg,
                              size: 8),
                          SizedBox(width: 7),
                          Text(cycleName ?? 'No Active Academic Cycle',
                              style: TextStyle(
                                  color: cycle == null
                                      ? AppColors.textSecondary
                                      : AppColors.autoApprovedFg,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ),
                    SizedBox(height: AppSpacing.sm),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Expanded(
                          child: Text('My Points',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 27,
                                height: 1.1,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.7,
                              ))),
                      if (cycle != null)
                        Text('Academic Cycle',
                            style: TextStyle(
                              color: AppColors.autoApprovedFg,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            )),
                    ]),
                    if (cycleDates != null) ...[
                      SizedBox(height: 5),
                      Text(cycleDates,
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 14)),
                    ],
                    SizedBox(height: AppSpacing.lg),
                    PointsTab()._pointsHero(total, maximum: totalCap),
                    SizedBox(height: AppSpacing.lg),
                    Row(children: [
                      Icon(Icons.pie_chart_outline_rounded,
                          color: AppColors.autoApprovedFg, size: 20),
                      SizedBox(width: 7),
                      Expanded(
                          child: Text('BREAKDOWN BY GROUP',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ))),
                      Text('Points / Cap',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          )),
                    ]),
                    SizedBox(height: AppSpacing.md),
                    if (groups.isEmpty)
                      _EmptyCreditsCard(
                          message:
                              'No points have been recorded for this cycle.')
                    else
                      for (final value in groups) ...[
                        Builder(builder: (context) {
                          final group = Map<String, dynamic>.from(value as Map);
                          final code = group['group'] as String? ?? 'group_i';
                          final groupType = _groupFromCode(code);
                          final points =
                              (group['points'] as num?)?.toInt() ?? 0;
                          final cap = (group['cap'] as num?)?.toInt() ?? 0;
                          final color = switch (groupType) {
                            ActivityGroup.groupI => AppColors.groupI,
                            ActivityGroup.groupII => AppColors.groupII,
                            ActivityGroup.groupIII => AppColors.groupIII,
                          };
                          final info = _groupInfo(groupType);
                          return PointsTab()._groupCard(
                            group: activityGroupLabel(groupType),
                            title: info.$1,
                            points: points,
                            maxPoints: cap,
                            icon: info.$2,
                            iconColor: color,
                            iconBackground: color.withValues(alpha: 0.14),
                            detail: info.$3,
                          );
                        }),
                        SizedBox(height: AppSpacing.md),
                      ],
                    SizedBox(height: AppSpacing.lg),
                    Row(children: [
                      Expanded(
                          child: Text('RECENT ACTIVITY CREDITS',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ))),
                      Text('$approvedCount Verified',
                          style: TextStyle(
                            color: AppColors.autoApprovedFg,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          )),
                    ]),
                    SizedBox(height: AppSpacing.md),
                    if (approvedHistory.isEmpty)
                      _EmptyCreditsCard(
                          message:
                              'Approved activity credits will appear here.')
                    else
                      for (final value in approvedHistory) ...[
                        _liveActivityCard(
                            Map<String, dynamic>.from(value as Map)),
                        SizedBox(height: AppSpacing.sm),
                      ],
                  ],
                ),
              );
            },
          ),
        ),
      );

  ActivityGroup _groupFromCode(String code) => switch (code) {
        'group_ii' => ActivityGroup.groupII,
        'group_iii' => ActivityGroup.groupIII,
        _ => ActivityGroup.groupI,
      };

  (String, IconData, String) _groupInfo(ActivityGroup group) => switch (group) {
        ActivityGroup.groupI => (
            'Technical & Professional Development',
            Icons.terminal_rounded,
            'Hackathons, technical training and presentations.'
          ),
        ActivityGroup.groupII => (
            'Sports, Cultural & NSS',
            Icons.sports_martial_arts_rounded,
            'Sports, arts, volunteering and service activities.'
          ),
        ActivityGroup.groupIII => (
            'Leadership, Clubs & Social Impact',
            Icons.groups_rounded,
            'Student council, tech fests, outreach and green campus initiatives.'
          ),
      };

  Widget _liveActivityCard(Map<String, dynamic> item) {
    final code = item['activity_group'] as String? ?? 'group_i';
    final group = _groupFromCode(code);
    final groupName = activityGroupLabel(group);
    final status =
        (item['status'] as String? ?? 'submitted').replaceAll('_', ' ');
    final normalizedStatus = status.toLowerCase();
    final statusColor = switch (normalizedStatus) {
      'approved' || 'auto approved' => AppColors.autoApprovedFg,
      'rejected' || 'revoked' || 'needs resubmission' => AppColors.danger,
      _ => AppColors.warning,
    };
    final points = (item['points_awarded'] as num?)?.toInt() ?? 0;
    final title = item['title'] as String? ?? 'Activity';
    final date = item['activity_date'] as String? ?? '';
    final reason = item['review_reason'] as String? ?? '';
    return Container(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.whiteBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.workspace_premium_outlined,
                color: AppColors.onAccent, size: 21),
          ),
          SizedBox(width: 9),
          Expanded(
              child: Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700))),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(999)),
            child: Text(points > 0 ? '+$points Pts' : '$points Pts',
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
            runSpacing: 5,
            children: [
              Icon(Icons.calendar_today_outlined,
                  color: AppColors.textSecondary, size: 14),
              Text(date,
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              Text('|', style: TextStyle(color: AppColors.accent)),
              Text(groupName,
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              Text('|', style: TextStyle(color: AppColors.accent)),
              Text(status,
                  style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ]),
        if (reason.isNotEmpty) ...[
          SizedBox(height: 8),
          Text(reason,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        ],
      ]),
    );
  }
}

class _EmptyCreditsCard extends StatelessWidget {
  final String message;

  const _EmptyCreditsCard({
    this.message = 'Approved activity credits will appear here.',
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Center(
          child: Text(message,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        ),
      );
}
