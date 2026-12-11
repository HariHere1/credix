import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../models/certificate.dart';
import '../../models/student.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/section_header.dart';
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

  Widget _filterChip(String label, int count) {
    final selected = _filter == label;
    return ChoiceChip(
      label: Text('$label $count'),
      selected: selected,
      onSelected: (_) => setState(() => _filter = label),
      showCheckmark: false,
      selectedColor: AppColors.accent,
      backgroundColor: AppColors.surfaceVariant,
      labelStyle: TextStyle(color: selected ? AppColors.chipSelectedText : AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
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
