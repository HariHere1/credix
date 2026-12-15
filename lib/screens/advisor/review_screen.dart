import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/certificate.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/info_row.dart';
import '../../widgets/section_header.dart';
import '../../widgets/slide_confirm_button.dart';

class ReviewScreen extends StatelessWidget {
  final Certificate certificate;
  final String studentName;
  final VoidCallback onAction;

  const ReviewScreen(
      {super.key,
      required this.certificate,
      required this.studentName,
      required this.onAction});

  Future<void> _approve(BuildContext context) async {
    // Demo-only delay keeps the action loading state visible until this mock
    // update is replaced with the Supabase review RPC.
    await Future.delayed(Duration(milliseconds: 900));

    kMockCertificates.removeWhere((c) => c.id == certificate.id);
    kMockCertificates.add(certificate.copyWith(
        status: CertificateStatus.reviewed,
        pointsAwarded: certificate.pointsIfTrusted));
    onAction();

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            'Approved "${certificate.title}" (+${certificate.pointsIfTrusted} pts)')));

    // Let the confirmed state land briefly before leaving.
    await Future.delayed(Duration(milliseconds: 700));
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _correctAndApprove(BuildContext context) async {
    final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (_) => _CorrectApproveDialog(certificate: certificate));
    if (result != null && context.mounted) {
      final updatedType = result['type'] as String;
      final updatedPoints = result['points'] as int;
      kMockCertificates.removeWhere((c) => c.id == certificate.id);
      kMockCertificates.add(certificate.copyWith(
          status: CertificateStatus.reviewed,
          activityType: updatedType,
          pointsAwarded: updatedPoints));
      onAction();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              'Corrected & Approved: $updatedType (+$updatedPoints pts)')));
    }
  }

  Future<void> _reject(BuildContext context) async {
    final reason = await showDialog<String>(
        context: context, builder: (_) => _RejectDialog());
    if (reason == null || reason.trim().isEmpty) {
      throw StateError('Rejection cancelled');
    }
    // Demo-only delay keeps the rejection button in its saving state until
    // this mock update is replaced with the Supabase review RPC.
    await Future.delayed(Duration(milliseconds: 900));
    if (context.mounted) {
      kMockCertificates.removeWhere((c) => c.id == certificate.id);
      kMockCertificates.add(certificate.copyWith(
          status: CertificateStatus.rejected,
          rejectReason: reason.trim(),
          pointsAwarded: 0));
      onAction();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Rejected: "${certificate.title}"')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ef = certificate.extractedFields;
    return Scaffold(
      appBar: AppBar(title: Text('Review Certificate')),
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
                    InfoRow(label: 'Student', value: studentName),
                    InfoRow(label: 'Title', value: certificate.title),
                    InfoRow(
                        label: 'Claimed type', value: certificate.activityType),
                    InfoRow(
                        label: 'Upload date', value: certificate.uploadDate),
                    SizedBox(height: AppSpacing.sm),
                    Container(
                      height: 120,
                      decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.cardRadius),
                          border: Border.all(color: AppColors.border)),
                      child: Center(
                          child: Text(
                              'Preview placeholder (Mock file)\n${certificate.fileName}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: AppColors.textDisabled,
                                  fontSize: 12))),
                    ),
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
            SectionHeader(title: 'Flag reason'),
            SizedBox(height: AppSpacing.sm),
            Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Text(certificate.flagReason ?? 'Unspecified flag',
                    style: TextStyle(
                        color: AppColors.statusFlaggedFg,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
              ),
            ),
            SizedBox(height: AppSpacing.lg),
            SectionHeader(title: 'Points if trusted'),
            SizedBox(height: AppSpacing.sm),
            Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Text('${certificate.pointsIfTrusted} pts',
                    style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 18,
                        fontWeight: FontWeight.w800)),
              ),
            ),
            SizedBox(height: AppSpacing.lg),
            SectionHeader(title: 'Actions'),
            SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () => _correctAndApprove(context),
              icon: Icon(Icons.tune_rounded, size: 18),
              label: Text('Adjust activity or points'),
            ),
            SizedBox(height: AppSpacing.sm),
            SlideConfirmButton(
              label: 'Slide to reject',
              loadingLabel: 'Saving rejection...',
              confirmedLabel: 'Rejected',
              errorLabel: 'Rejection cancelled',
              fillColor: AppColors.error,
              thumbColor: AppColors.error,
              onConfirm: () => _reject(context),
            ),
            SizedBox(height: AppSpacing.sm),
            SlideConfirmButton(
              label: 'Slide to approve +${certificate.pointsIfTrusted} pts',
              loadingLabel: 'Saving approval...',
              confirmedLabel: 'Approved',
              onConfirm: () => _approve(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _CorrectApproveDialog extends StatefulWidget {
  final Certificate certificate;
  const _CorrectApproveDialog({required this.certificate});

  @override
  State<_CorrectApproveDialog> createState() => _CorrectApproveDialogState();
}

class _CorrectApproveDialogState extends State<_CorrectApproveDialog> {
  late String _type;
  late TextEditingController _pointsCtrl;

  @override
  void initState() {
    super.initState();
    _type = kActivityTypes.contains(widget.certificate.activityType)
        ? widget.certificate.activityType
        : kActivityTypes.first;
    _pointsCtrl = TextEditingController(
        text: widget.certificate.pointsIfTrusted.toString());
  }

  @override
  void dispose() {
    _pointsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Correct & Approve'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Modify the activity type and points before approving.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration:
                  InputDecoration(labelText: 'Corrected Activity Type'),
              dropdownColor: AppColors.surface,
              items: kActivityTypes
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _type = v ?? _type),
            ),
            SizedBox(height: AppSpacing.md),
            TextFormField(
                controller: _pointsCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: 'Points Awarded')),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel')),
        SizedBox(
          width: 190,
          child: SlideConfirmButton(
            height: 48,
            thumbSize: 38,
            label: 'Slide to approve',
            loadingLabel: 'Saving...',
            confirmedLabel: 'Approved',
            onConfirm: () async {
              // Keep the dialog's confirm control in its loading state while
              // the mock save runs. The Supabase RPC will replace this delay.
              await Future.delayed(Duration(milliseconds: 900));
              final pts = int.tryParse(_pointsCtrl.text.trim()) ??
                  widget.certificate.pointsIfTrusted;
              if (context.mounted) {
                Navigator.of(context).pop({'type': _type, 'points': pts});
              }
            },
          ),
        ),
      ],
    );
  }
}

class _RejectDialog extends StatefulWidget {
  const _RejectDialog();

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Reject Certificate'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              'Specify why this certificate is being rejected. The student will see this note.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          SizedBox(height: AppSpacing.md),
          TextField(
              controller: _ctrl,
              maxLines: 3,
              decoration: InputDecoration(
                  labelText: 'Rejection Reason',
                  hintText:
                      'e.g. Incomplete details, invalid signature, unaccredited event...',
                  alignLabelWithHint: true)),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            if (_ctrl.text.trim().isNotEmpty) {
              Navigator.of(context).pop(_ctrl.text.trim());
            }
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
          child: Text('Reject'),
        ),
      ],
    );
  }
}
