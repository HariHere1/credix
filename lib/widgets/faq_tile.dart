import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'section_header.dart';

/// A compact "Frequently asked" accordion section for dashboards.
class FaqSection extends StatelessWidget {
  final bool advisor;

  const FaqSection({super.key, this.advisor = false});

  static const _studentItems = [
    (
      'How do I upload a certificate?',
      'Open the Certificates tab, tap Upload, choose a PDF/JPG/PNG file, pick the activity type, and submit. It goes to pending review.',
    ),
    (
      'How are points calculated?',
      'Points come from the activity rulebook, capped at 40 per group. Group I, II and III max out, with 120 total for the year.',
    ),
    (
      'How does advisor review work?',
      'Advisors get a review queue of flagged certificates. They can Approve, Correct & Approve, or Reject each one, which updates the student\'s points and status.',
    ),
    (
      'Can I re-upload after rejection?',
      'Yes. Submit a corrected certificate from the Certificates tab; it creates a new pending entry linked to your activity.',
    ),
  ];

  static const _advisorItems = [
    (
      'How does auto-approval work?',
      'Certificates that pass the configured confidence checks can be approved automatically. Lower-confidence items remain in the review queue.',
    ),
    (
      'Why was a certificate flagged?',
      'A certificate can be flagged for a duplicate, possible tampering, or a mismatch between the student and document details.',
    ),
    (
      'How do I sync points?',
      'Open Analytics, review pending and flagged items, then confirm the student and point totals in the sync dialog.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final items = advisor ? _advisorItems : _studentItems;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: 'FAQs'),
        SizedBox(height: AppSpacing.md),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++)
                FaqTile(question: items[i].$1, answer: items[i].$2, showDivider: i < items.length - 1),
            ],
          ),
        ),
      ],
    );
  }
}

class FaqTile extends StatelessWidget {
  final String question;
  final String answer;
  final bool showDivider;

  const FaqTile({
    super.key,
    required this.question,
    required this.answer,
    this.showDivider = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.cardPadding),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: EdgeInsets.only(bottom: AppSpacing.md),
            title: Text(
              question,
              style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
            ),
            iconColor: AppColors.accent,
            collapsedIconColor: AppColors.textSecondary,
            visualDensity: VisualDensity.compact,
            children: [
              Text(
                answer,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.5),
              ),
            ],
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: AppSpacing.cardPadding,
            endIndent: AppSpacing.cardPadding,
          ),
      ],
    );
  }
}
