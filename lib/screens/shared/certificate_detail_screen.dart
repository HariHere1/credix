import 'package:flutter/material.dart';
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
    final ef = certificate.extractedFields;
    final statusLabel = switch (certificate.status) {
      CertificateStatus.pending => 'Pending',
      CertificateStatus.autoApproved => 'Auto-Approved',
      CertificateStatus.flagged => 'Flagged',
      CertificateStatus.reviewed => 'Reviewed',
      CertificateStatus.rejected => 'Rejected',
    };

    return Scaffold(
      appBar: AppBar(title: Text('Certificate')),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppSpacing.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(title: 'Certificate'),
            SizedBox(height: AppSpacing.sm),
            Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    InfoRow(label: 'Title', value: certificate.title),
                    InfoRow(label: 'Activity type', value: certificate.activityType),
                    InfoRow(label: 'File name', value: certificate.fileName),
                    InfoRow(label: 'Upload date', value: certificate.uploadDate),
                  ],
                ),
              ),
            ),
            SizedBox(height: AppSpacing.lg),
            SectionHeader(title: 'Extracted details'),
            SizedBox(height: AppSpacing.sm),
            Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    InfoRow(label: 'Detected type', value: ef.detectedType),
                    InfoRow(label: 'Issuer', value: ef.issuer),
                    InfoRow(label: 'Duration', value: ef.duration),
                    InfoRow(label: 'Grade', value: ef.grade),
                    InfoRow(label: 'Completion date', value: ef.completionDate),
                  ],
                ),
              ),
            ),
            SizedBox(height: AppSpacing.lg),
            SectionHeader(title: 'Status'),
            SizedBox(height: AppSpacing.sm),
            Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusChip(status: certificate.status),
                        SizedBox(width: AppSpacing.sm),
                        Text(statusLabel, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                      ],
                    ),
                    if (certificate.flagReason != null) ...[
                      SizedBox(height: AppSpacing.md),
                      Text('Flag reason', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                      SizedBox(height: 2),
                      Text(certificate.flagReason!, style: TextStyle(color: AppColors.statusFlaggedFg, fontSize: 13)),
                    ],
                    if (certificate.rejectReason != null) ...[
                      SizedBox(height: AppSpacing.md),
                      Text('Reject reason', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                      SizedBox(height: 2),
                      Text(certificate.rejectReason!, style: TextStyle(color: AppColors.statusRejectedFg, fontSize: 13)),
                    ],
                  ],
                ),
              ),
            ),
            if (certificate.pointsAwarded > 0) ...[
              SizedBox(height: AppSpacing.lg),
              SectionHeader(title: 'Points'),
              SizedBox(height: AppSpacing.sm),
              Card(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Text(
                    '+${certificate.pointsAwarded} points awarded',
                    style: TextStyle(color: AppColors.accent, fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
