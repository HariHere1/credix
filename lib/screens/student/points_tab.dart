import 'package:flutter/material.dart';

import '../../backend/supabase_config.dart';
import '../../data/mock_data.dart';
import '../../models/certificate.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/circular_progress_gauge.dart';
import '../../widgets/section_header.dart';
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
          SizedBox(height: AppSpacing.sm),
          _pointsHero(total),
          SizedBox(height: AppSpacing.lg),
          SectionHeader(
            title: 'Points by group',
            trailing: Text('40 max / group', style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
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
            detail: 'Student council, tech fests, outreach and green campus initiatives.',
          ),
          SizedBox(height: AppSpacing.lg),
          SectionHeader(
            title: 'Recent activity credits',
            trailing: Text('${approved.length} verified', style: TextStyle(color: AppColors.autoApprovedFg, fontSize: 13, fontWeight: FontWeight.w700)),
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
      ),
    );
  }

  Widget _pointsHero(int total) {
    const maximum = kTotalPointsRequirement;
    final remaining = (maximum - total).clamp(0, maximum);
    final percent = ((total / maximum) * 100).round().clamp(0, 100);
    return Container(
      padding: EdgeInsets.all(AppSpacing.lg + 2),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        colors: AppColors.darkMode
            ? [Color(0xFF143A2B), Color(0xFF0B231A)]
            : [Color(0xFF0F6B4F), Color(0xFF104B37)],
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
                            fontFeatures: [FontFeature.tabularFigures()],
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
                            fontSize: 12,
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
    final progress = (points / kPointsPerGroupCap).clamp(0.0, 1.0);
    return Container(
      padding: EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(AppColors.surfaceElevated, iconColor, 0.09)!,
            AppColors.surfaceElevated,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: iconColor.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: iconColor.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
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
                          fontSize: 12,
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w700)),
                  SizedBox(height: 2),
                  Text(title,
                      maxLines: 2,
                      softWrap: true,
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600)),
                ]),
          ),
          Text('$points',
              style: TextStyle(
                  color: points == 0 ? AppColors.textSecondary : AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()])),
          Padding(
            padding: EdgeInsets.only(top: 3, left: 3),
            child: Text('/ $kPointsPerGroupCap pts',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ),
        ]),
        SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              color: iconColor,
              backgroundColor: iconColor.withValues(alpha: 0.13)),
        ),
        if (points > 0 && chips.isNotEmpty) ...[
          SizedBox(height: 11),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: chips.map((chip) => Text(chip,
                style: TextStyle(color: iconColor, fontSize: 13,
                    fontWeight: FontWeight.w600))).toList(),
          ),
        ] else if (points > 0 && detail.isNotEmpty) ...[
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
    final groupColor = switch (certificate.group) {
      ActivityGroup.groupI => AppColors.groupI,
      ActivityGroup.groupII => AppColors.groupII,
      ActivityGroup.groupIII => AppColors.groupIII,
    };
    final groupOnColor = certificate.group == ActivityGroup.groupIII
        ? AppColors.textPrimary
        : AppColors.onAccent;
    return Container(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color.lerp(AppColors.surfaceElevated, groupColor, 0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: groupColor.withValues(alpha: 0.24)),
      ),
      child: Column(children: [
        Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: groupColor,
                borderRadius: BorderRadius.circular(12)),
            child: Icon(_activityIcon(certificate.activityType),
                color: groupOnColor, size: 21),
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
                color: groupColor,
                borderRadius: BorderRadius.circular(999)),
            child: Text('+${certificate.pointsAwarded} Pts',
                style: TextStyle(
                    color: groupOnColor,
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
          Text(' • ', style: TextStyle(color: AppColors.accent)),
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
            label: Text('View Certificate', style: TextStyle(fontSize: 12)),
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
                return Center(child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Could not load your points.'),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _reload, child: const Text('Try again')),
                  ]),
                ));
              }
              final result = snapshot.data ?? const <String, dynamic>{};
              final total = (result['total_points'] as num?)?.toInt() ?? 0;
              final totalCap = (result['total_cap'] as num?)?.toInt() ?? 0;
              final groups = (result['groups'] as List<dynamic>?) ?? const [];
              final history = (result['history'] as List<dynamic>?) ?? const [];
              final cycle = result['cycle'] as Map<String, dynamic>?;
              return RefreshIndicator(
                onRefresh: _reload,
                child: ListView(padding: EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.xl,
                ), children: [
                  const ScreenHeader(title: 'Points'),
                  const SizedBox(height: 12),
                  Card(color: AppColors.accent, child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${cycle?['name'] ?? 'Current academic cycle'}', style: const TextStyle(color: Colors.white70)),
                      const SizedBox(height: 8),
                      Text('$total / $totalCap points', style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: totalCap == 0 ? 0 : (total / totalCap).clamp(0, 1), minHeight: 8),
                    ]),
                  )),
                  const SizedBox(height: 14),
                  const SectionHeader(title: 'Points by group'),
                  const SizedBox(height: 6),
                  if (groups.isEmpty)
                    const Card(child: ListTile(title: Text('No active academic cycle is configured.')))
                  else
                    for (final value in groups)
                      Builder(builder: (context) {
                        final group = Map<String, dynamic>.from(value as Map);
                        final code = group['group'] as String? ?? '';
                        final label = switch (code) {
                          'group_ii' => 'Group II',
                          'group_iii' => 'Group III',
                          _ => 'Group I',
                        };
                        final points = (group['points'] as num?)?.toInt() ?? 0;
                        final cap = (group['cap'] as num?)?.toInt() ?? 0;
                        return Card(child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [Expanded(child: Text(label, style: Theme.of(context).textTheme.titleMedium)), Text('$points / $cap pts')]),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(value: cap == 0 ? 0 : (points / cap).clamp(0, 1)),
                          ]),
                        ));
                      }),
                  const SizedBox(height: 14),
                  const SectionHeader(title: 'Recent activity'),
                  const SizedBox(height: 6),
                  if (history.isEmpty)
                    const Card(child: ListTile(title: Text('No certificates have been submitted in this cycle.')))
                  else
                    for (final value in history)
                      Builder(builder: (context) {
                        final item = Map<String, dynamic>.from(value as Map);
                        return Card(child: ListTile(
                          title: Text(item['title'] as String? ?? 'Activity'),
                          subtitle: Text('${item['status'] ?? ''} · ${item['activity_date'] ?? ''}${(item['review_reason'] as String? ?? '').isEmpty ? '' : '\n${item['review_reason']}'}'),
                          isThreeLine: (item['review_reason'] as String? ?? '').isNotEmpty,
                          trailing: Text('${item['points_awarded'] ?? 0} pts'),
                        ));
                      }),
                ]),
              );
            },
          ),
        ),
      );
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
