import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/certificate.dart';
import '../../models/student.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/group_points_card.dart';
import '../../widgets/section_header.dart';

class StudentDetailScreen extends StatelessWidget {
  final Student student;

  const StudentDetailScreen({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    final points = getStudentPoints(student.id);
    final gi = getGroupPoints(student.id, ActivityGroup.groupI);
    final gii = getGroupPoints(student.id, ActivityGroup.groupII);
    final giii = getGroupPoints(student.id, ActivityGroup.groupIII);
    final progress = (points / kTotalPointsRequirement).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(title: Text(student.name)),
      body: ListView(
        padding: EdgeInsets.all(AppSpacing.pagePadding),
        children: [
          Card(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(student.rollNo, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                SizedBox(height: AppSpacing.xs),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('$points', style: TextStyle(color: AppColors.textPrimary, fontSize: 28, fontWeight: FontWeight.w800)),
                  Padding(padding: EdgeInsets.only(bottom: 4), child: Text(' / $kTotalPointsRequirement points', style: TextStyle(color: AppColors.textSecondary, fontSize: 13))),
                  Spacer(),
                  Text(points >= 120 ? 'Requirement met' : '${120 - points} remaining', style: TextStyle(color: points >= 120 ? AppColors.autoApprovedFg : AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
                SizedBox(height: AppSpacing.sm),
                ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: progress, minHeight: 7, color: AppColors.accentDark, backgroundColor: AppColors.surfaceVariant)),
                SizedBox(height: AppSpacing.sm),
                Text('Degree requirement across four years', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ]),
            ),
          ),
          SizedBox(height: AppSpacing.lg),
          SectionHeader(title: 'Points by group'),
          SizedBox(height: AppSpacing.sm),
          GroupPointsCard(groupLabel: activityGroupLabel(ActivityGroup.groupI), earned: gi, max: kPointsPerGroupCap, color: AppColors.groupI),
          SizedBox(height: AppSpacing.sm),
          GroupPointsCard(groupLabel: activityGroupLabel(ActivityGroup.groupII), earned: gii, max: kPointsPerGroupCap, color: AppColors.groupII),
          SizedBox(height: AppSpacing.sm),
          GroupPointsCard(groupLabel: activityGroupLabel(ActivityGroup.groupIII), earned: giii, max: kPointsPerGroupCap, color: AppColors.groupIII),
        ],
      ),
    );
  }
}
