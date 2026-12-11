import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../models/certificate.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/info_row.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_chip.dart';

class CertificateDetailScreen extends StatelessWidget {
  final Certificate certificate;

  const CertificateDetailScreen({super.key, required this.certificate});

  @override
  Widget build(BuildContext context) {
    final fields = certificate.extractedFields;
    final isRejected = certificate.status == CertificateStatus.rejected;
    final isFlagged = certificate.status == CertificateStatus.flagged;
    final reuploadAttempts = kMockCertificates
        .firstWhere((item) => item.id == certificate.id, orElse: () => certificate)
        .reuploadAttempts;
    final actionLabel = isFlagged
        ? 'Fix Activity Details'
        : isRejected
            ? 'Re-upload'
            : 'Done';
    final canReupload = !isRejected || reuploadAttempts < 3;

    return Scaffold(
      appBar: AppBar(title: const Text('Certificate')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        children: [
          const SectionHeader(title: 'Status'),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusChip(status: certificate.status),
                  if (certificate.flagReason != null &&
                      certificate.flagReason!.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text('Flag reason', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(certificate.flagReason!, style: TextStyle(color: AppColors.statusFlaggedFg, fontSize: 13)),
                  ],
                  if (certificate.rejectReason != null &&
                      certificate.rejectReason!.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text('Rejection reason', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(certificate.rejectReason!, style: TextStyle(color: AppColors.statusRejectedFg, fontSize: 13)),
                  ],
                  if (isRejected) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text('Attempt $reuploadAttempts of 3', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Certificate'),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  _row('Title', certificate.title),
                  _row('Activity type', certificate.activityType),
                  _row('File name', certificate.fileName),
                  _row('Upload date', certificate.uploadDate),
                ].whereType<Widget>().toList(),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Extracted details'),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  _row('Detected type', fields.detectedType),
                  _row('Issuer', fields.issuer),
                  _row('Duration', fields.duration),
                  _row('Grade', fields.grade),
                  _row('Completion date', fields.completionDate),
                ].whereType<Widget>().toList(),
              ),
            ),
          ),
          if (certificate.pointsAwarded > 0) ...[
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(title: 'Points'),
            const SizedBox(height: AppSpacing.sm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  '+${certificate.pointsAwarded} points awarded',
                  style: TextStyle(color: AppColors.accent, fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: canReupload
                  ? () {
                      if (isFlagged) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Update the activity details before resubmitting.')),
                        );
                      } else if (isRejected) {
                        final index = kMockCertificates.indexWhere(
                          (item) => item.id == certificate.id,
                        );
                        if (index >= 0) {
                          kMockCertificates[index] = certificate.copyWith(
                            reuploadAttempts: kMockCertificates[index].reuploadAttempts + 1,
                          );
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Certificate re-uploaded for review.')),
                        );
                        Navigator.of(context).maybePop();
                      } else {
                        Navigator.of(context).maybePop();
                      }
                    }
                  : null,
              child: Text(actionLabel),
            ),
          ),
        ],
      ),
    );
  }

  Widget? _row(String label, String value) {
    if (value.trim().isEmpty || value.trim().toUpperCase() == 'N/A') {
      return null;
    }
    return InfoRow(label: label, value: value);
  }
}
