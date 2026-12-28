import 'package:flutter/material.dart';

import '../../backend/supabase_config.dart';
import '../../data/mock_data.dart';
import '../../models/certificate.dart';
import '../../models/student.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/section_header.dart';
import '../../modules/claims/supabase_credix_repository.dart';
import 'student_detail_screen.dart';

class StudentsTab extends StatefulWidget {
  const StudentsTab({super.key});

  @override
  State<StudentsTab> createState() => _StudentsTabState();
}

class _StudentsTabState extends State<StudentsTab> {
  String _query = '';
  String _filter = 'All';
  final _searchCtrl = TextEditingController();
  final _repository = SupabaseConfig.isConfigured
      ? SupabaseCredixRepository()
      : null;
  late Future<List<Map<String, dynamic>>> _liveRoster;

  @override
  void initState() {
    super.initState();
    if (_repository != null) _liveRoster = _repository.advisorRoster();
  }

  Future<void> _reloadLiveRoster() async {
    if (_repository == null) return;
    setState(() {
      _liveRoster = _repository.advisorRoster();
    });
    try {
      await _liveRoster;
    } catch (_) {
      // FutureBuilder renders the error and retry action.
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matchesFilter(Student student, [String? filter]) {
    final points = getStudentPoints(student.id);
    return switch (filter ?? _filter) {
      'Not started' => points == 0,
      'Eligible' => points >= kTotalPointsRequirement,
      'In progress' => points > 0 && points < kTotalPointsRequirement,
      _ => true,
    };
  }

  int _countFor(String filter) => kMockStudents
      .where((student) => _matchesFilter(student, filter))
      .length;

  @override
  Widget build(BuildContext context) {
    if (_repository != null) return _liveRosterView();
    final query = _query.trim().toLowerCase();
    final filtered = kMockStudents.where((student) {
      final matchesQuery = query.isEmpty ||
          student.name.toLowerCase().contains(query) ||
          student.rollNo.toLowerCase().contains(query);
      return matchesQuery && _matchesFilter(student);
    }).toList();
    final filters = ['All', 'In progress', 'Eligible', 'Not started'];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.pagePadding),
              child: ScreenHeader(title: 'Students', eyebrow: 'ADVISOR / ROSTER'),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(AppSpacing.pagePadding, AppSpacing.xs, AppSpacing.pagePadding, AppSpacing.md),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Search name or roll number',
                  filled: true,
                  fillColor: AppColors.surface,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  prefixIcon: Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? EmptyState(icon: Icons.person_search_rounded, title: 'No students found', subtitle: 'Try another name or roll number.')
                  : ListView(
                      padding: EdgeInsets.fromLTRB(AppSpacing.pagePadding, 0, AppSpacing.pagePadding, AppSpacing.lg),
                      children: [
                        SectionHeader(title: 'Student roster', trailing: Text('${filtered.length} students', style: TextStyle(color: AppColors.textSecondary, fontSize: 13))),
                        SizedBox(height: AppSpacing.sm),
                        SizedBox(
                          height: 48,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: EdgeInsets.only(right: AppSpacing.pagePadding),
                            children: [
                              for (var index = 0; index < filters.length; index++) ...[
                                _filterChip(filters[index], _countFor(filters[index])),
                                if (index != filters.length - 1) SizedBox(width: AppSpacing.sm),
                              ],
                            ],
                          ),
                        ),
                        SizedBox(height: AppSpacing.sm),
                        ...filtered.map(_studentCard),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _liveRosterView() => Scaffold(
        body: SafeArea(
          bottom: false,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _liveRoster,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Could not load your assigned students.'),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _reloadLiveRoster, child: const Text('Try again')),
                  ]),
                ));
              }
              final all = snapshot.data ?? const <Map<String, dynamic>>[];
              final query = _query.trim().toLowerCase();
              final matching = all.where((row) => query.isEmpty ||
                  (row['display_name'] as String? ?? '').toLowerCase().contains(query) ||
                  (row['roll_number'] as String? ?? '').toLowerCase().contains(query)).toList();
              final filtered = matching.where((row) {
                final points = (row['points'] as num?)?.toInt() ?? 0;
                final cap = (row['total_cap'] as num?)?.toInt() ?? 0;
                return switch (_filter) {
                  'Eligible' => cap > 0 && points >= cap,
                  'In progress' => points > 0 && points < cap,
                  _ => true,
                };
              }).toList();
              final filters = ['All', 'In progress', 'Eligible'];
              final eligible = all.where((row) {
                final cap = (row['total_cap'] as num?)?.toInt() ?? 0;
                return cap > 0 && ((row['points'] as num?)?.toInt() ?? 0) >= cap;
              }).length;
              return RefreshIndicator(
                onRefresh: _reloadLiveRoster,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.lg),
                  children: [
                    ScreenHeader(title: 'Students', eyebrow: 'ADVISOR / ROSTER'),
                    Padding(
                      padding: EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.md),
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (value) => setState(() => _query = value),
                        decoration: InputDecoration(
                          hintText: 'Search name or roll number',
                          filled: true,
                          fillColor: AppColors.surface,
                          prefixIcon: Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
                          suffixIcon: _query.isEmpty ? null : IconButton(
                            tooltip: 'Clear search', icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () { _searchCtrl.clear(); setState(() => _query = ''); },
                          ),
                        ),
                      ),
                    ),
                    _liveRequirementCard(all.length, eligible),
                    const SizedBox(height: AppSpacing.md),
                    Row(children: [
                      Expanded(child: Text('Student roster', style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700))),
                      Text('${filtered.length} ${filtered.length == 1 ? 'student' : 'students'}', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ]),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(height: 38, child: ListView(scrollDirection: Axis.horizontal, children: [
                      for (final filter in filters) ...[
                        _filterChip(filter, all.where((row) {
                            final points = (row['points'] as num?)?.toInt() ?? 0;
                            final cap = (row['total_cap'] as num?)?.toInt() ?? 0;
                            return switch (filter) {
                              'Eligible' => cap > 0 && points >= cap,
                              'In progress' => points > 0 && points < cap,
                              _ => true,
                            };
                          }).length),
                        if (filter != 'Eligible') const SizedBox(width: AppSpacing.sm),
                      ],
                    ])),
                    const SizedBox(height: AppSpacing.sm),
                    if (filtered.isEmpty)
                      const EmptyState(icon: Icons.person_search_rounded, title: 'No students found', subtitle: 'There are no assigned students in this view.')
                    else ...filtered.map(_liveStudentCard),
                  ],
                ),
              );
            },
          ),
        ),
      );

  Widget _liveStudentCard(Map<String, dynamic> row) {
    final points = (row['points'] as num?)?.toInt() ?? 0;
    final cap = (row['total_cap'] as num?)?.toInt() ?? 0;
    final name = row['display_name'] as String? ?? 'Student';
    final eligible = cap > 0 && points >= cap;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => LiveAdvisorStudentDetailScreen(studentId: row['student_user_id'] as String, repository: _repository!),
          )),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CircleAvatar(radius: 20, backgroundColor: AppColors.accentSoft, child: Text(name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).take(2).map((part) => part[0]).join().toUpperCase(), style: TextStyle(color: AppColors.accentDark, fontSize: 12, fontWeight: FontWeight.w700))),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
                  Text('${row['roll_number'] ?? ''} · ${row['department'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ])),
                const SizedBox(width: AppSpacing.xs),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('$points / $cap pts', style: TextStyle(color: eligible ? AppColors.autoApprovedFg : AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                  Text(cap <= 0 ? 'Cycle unavailable' : eligible ? 'Requirement met' : '${(cap - points).clamp(0, cap)} remaining', style: TextStyle(color: eligible ? AppColors.autoApprovedFg : AppColors.textSecondary, fontSize: 10, fontWeight: FontWeight.w600)),
                ]),
              ]),
              const SizedBox(height: AppSpacing.md),
              ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(value: cap <= 0 ? 0 : (points / cap).clamp(0.0, 1.0), minHeight: 5, backgroundColor: AppColors.surfaceVariant, color: eligible ? AppColors.autoApprovedFg : AppColors.accent)),
              const SizedBox(height: AppSpacing.sm),
              Row(children: [
                Icon(Icons.history_rounded, size: 14, color: AppColors.accentDark),
                const SizedBox(width: 5),
                Expanded(child: Text('View points and submissions', style: TextStyle(color: AppColors.accentDark, fontSize: 11, fontWeight: FontWeight.w600))),
                Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _liveRequirementCard(int total, int eligible) {
    final progress = total == 0 ? 0.0 : eligible / total;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.school_outlined, color: AppColors.accentDark, size: 18),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text('Degree requirement', style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600))),
            Text('${(progress * 100).round()}% eligible', style: TextStyle(color: AppColors.autoApprovedFg, fontSize: 11, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: AppSpacing.sm),
          Text('$eligible of $total assigned students have reached their point cap.', style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: progress, minHeight: 7, backgroundColor: AppColors.surfaceVariant, color: AppColors.accent)),
        ]),
      ),
    );
  }

  Widget _filterChip(String label, int count) {
    final selected = _filter == label;
    return ChoiceChip(
      label: Text('$label $count'),
      selected: selected,
      onSelected: (_) => setState(() => _filter = label),
      showCheckmark: false,
      selectedColor: AppColors.textPrimary,
      backgroundColor: AppColors.surfaceVariant,
      labelStyle: TextStyle(color: selected ? Colors.white : AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
      side: BorderSide(color: AppColors.border, width: 1),
    );
  }

  Widget _studentCard(Student student) {
    final points = getStudentPoints(student.id);
    final eligible = points >= kTotalPointsRequirement;
    final notStarted = points == 0;
    final remaining = (kTotalPointsRequirement - points).clamp(0, kTotalPointsRequirement);
    final groupColors = [AppColors.groupI, AppColors.groupII, AppColors.groupIII];
    final groups = ActivityGroup.values;

    return Padding(
      padding: EdgeInsets.only(bottom: AppSpacing.sm),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StudentDetailScreen(student: student))),
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CircleAvatar(radius: 20, backgroundColor: AppColors.accentSoft, child: Text(student.name.split(' ').map((part) => part.isEmpty ? '' : part[0]).take(2).join().toUpperCase(), style: TextStyle(color: AppColors.accentDark, fontSize: 12, fontWeight: FontWeight.w700))),
                SizedBox(width: AppSpacing.md),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(student.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                  Text(student.rollNo, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ])),
                SizedBox(width: AppSpacing.xs),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('$points / $kTotalPointsRequirement pts', style: TextStyle(color: eligible ? AppColors.autoApprovedFg : AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                  Text(notStarted ? 'Not started' : eligible ? 'Requirement met' : '$remaining remaining', style: TextStyle(color: notStarted ? AppColors.textSecondary : eligible ? AppColors.autoApprovedFg : AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
                ]),
                SizedBox(width: AppSpacing.xs),
                Icon(Icons.chevron_right_rounded, size: 24, color: AppColors.textSecondary),
              ]),
              SizedBox(height: AppSpacing.md),
              if (notStarted)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
                  decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(10)),
                  child: Text('No group points recorded yet', style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
                )
              else
                Row(
                  children: [
                    for (var i = 0; i < groups.length; i++) ...[
                      Expanded(child: _groupSegment(student.id, groups[i], groupColors[i])),
                      if (i < groups.length - 1) SizedBox(width: AppSpacing.sm),
                    ],
                  ],
                ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _groupSegment(String studentId, ActivityGroup group, Color color) {
    final points = getGroupPoints(studentId, group);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(activityGroupLabel(group), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
      SizedBox(height: 5),
      ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: points / kPointsPerGroupCap, minHeight: 6, color: color, backgroundColor: AppColors.surfaceVariant)),
      SizedBox(height: 3),
      Text('$points / $kPointsPerGroupCap', style: TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600)),
    ]);
  }
}

String _advisorDate(dynamic value) {
  final raw = value?.toString() ?? '';
  final date = DateTime.tryParse(raw);
  if (date == null) return raw.isEmpty ? 'Date unavailable' : raw;
  final local = date.toLocal();
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${local.day} ${months[local.month - 1]} ${local.year}';
}

class LiveAdvisorStudentDetailScreen extends StatelessWidget {
  const LiveAdvisorStudentDetailScreen({
    required this.studentId,
    required this.repository,
    super.key,
  });

  final String studentId;
  final SupabaseCredixRepository repository;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Student progress')),
        body: FutureBuilder<Map<String, dynamic>>(
          future: repository.advisorStudentDetail(studentId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Could not load this student: ${snapshot.error}'),
              ));
            }
            final detail = snapshot.data ?? const <String, dynamic>{};
            final groups = (detail['groups'] as List<dynamic>?) ?? const [];
            final submissions = (detail['recent_submissions'] as List<dynamic>?) ?? const [];
            final points = (detail['points'] as num?)?.toInt() ?? 0;
            final totalCap = (detail['total_cap'] as num?)?.toInt() ?? 0;
            final progress = totalCap <= 0
                ? 0.0
                : (points / totalCap).clamp(0.0, 1.0);
            return ListView(padding: EdgeInsets.all(AppSpacing.pagePadding), children: [
              Card(child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(detail['display_name'] as String? ?? 'Student', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 6),
                  Text('${detail['roll_number'] ?? ''} · ${detail['department'] ?? ''}'),
                  Text('${detail['entry_type'] ?? ''} · ${detail['batch_start_year'] ?? ''}-${detail['batch_end_year'] ?? ''}'),
                  const SizedBox(height: 14),
                  Text('$points / $totalCap points', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: AppColors.surfaceVariant,
                      color: AppColors.accent,
                    ),
                  ),
                ]),
              )),
              const SizedBox(height: 14),
              const SectionHeader(title: 'Points by group'),
              const SizedBox(height: 6),
              for (final value in groups)
                Builder(builder: (context) {
                  final group = Map<String, dynamic>.from(value as Map);
                  return Card(child: ListTile(
                    title: Text(switch (group['group']) {
                      'group_ii' => 'Group II',
                      'group_iii' => 'Group III',
                      _ => 'Group I',
                    }),
                    trailing: Text('${group['points'] ?? 0} / ${group['cap'] ?? 0} pts'),
                  ));
                }),
              const SizedBox(height: 14),
              const SectionHeader(title: 'Recent submissions'),
              const SizedBox(height: 6),
              if (submissions.isEmpty)
                const Card(child: ListTile(title: Text('No submissions yet.')))
              else
                for (final value in submissions)
                  Builder(builder: (context) {
                    final item = Map<String, dynamic>.from(value as Map);
                    return Card(child: ListTile(
                      title: Text(item['title'] as String? ?? 'Activity'),
                      subtitle: Text(_advisorDate(item['created_at'])),
                      trailing: Text('${item['points_awarded'] ?? 0} pts'),
                    ));
                  }),
            ]);
          },
        ),
      );
}
