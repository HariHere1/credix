import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../models/certificate.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/status_chip.dart';
import '../shared/certificate_detail_screen.dart';
import 'upload_screen.dart';
import '../../models/student.dart';

class CertificatesTab extends StatefulWidget {
  final Student student;
  const CertificatesTab({super.key, this.student = kMockStudent});

  @override
  State<CertificatesTab> createState() => _CertificatesTabState();
}

class _CertificatesTabState extends State<CertificatesTab> {
  String _filter = 'All';

  List<Certificate> get _certificates =>
      getStudentCertificates(widget.student.id);

  bool _isApproved(Certificate certificate) =>
      certificate.status == CertificateStatus.autoApproved ||
      certificate.status == CertificateStatus.reviewed;

  bool _needsAttention(Certificate certificate) =>
      certificate.status == CertificateStatus.flagged ||
      certificate.status == CertificateStatus.rejected;

  bool _isPending(Certificate certificate) =>
      certificate.status == CertificateStatus.pending;

  @override
  Widget build(BuildContext context) {
    final certificates = _certificates;
    final approved = certificates.where(_isApproved).toList();
    final attention = certificates.where(_needsAttention).toList();
    final pending = certificates.where(_isPending).toList();
    final visible = switch (_filter) {
      'Needs Attention' => attention,
      'Pending' => pending,
      'Approved' => approved,
      _ => certificates,
    };

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.pagePadding),
            child: ScreenHeader(title: 'Certificates'),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.pagePadding,
                AppSpacing.sm,
                AppSpacing.pagePadding,
                88,
              ),
              children: [
                if (attention.isNotEmpty) ...[
                  _attentionBanner(attention.length),
                  SizedBox(height: AppSpacing.md),
                ],
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip('All', certificates.length),
                      SizedBox(width: 8),
                      _filterChip('Needs Attention', attention.length),
                      SizedBox(width: 8),
                      _filterChip('Pending', pending.length),
                      SizedBox(width: 8),
                      _filterChip('Approved', approved.length),
                    ],
                  ),
                ),
                SizedBox(height: AppSpacing.sm),
                if (_filter == 'All') ...[
                  _section('Needs attention', attention, AppColors.danger),
                  _section('In progress', pending, AppColors.textSecondary),
                  _section('Approved', approved, AppColors.accent),
                ] else if (visible.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                    child: Center(
                      child: Text(
                        'No certificates in this view.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                else
                  _section(_filter, visible, AppColors.accent),
                SizedBox(height: AppSpacing.sm),
                _guidelinesCard(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openUpload,
        icon: Icon(Icons.add, color: AppColors.onAccent, size: 20),
        label: Text(
          'Upload Certificate',
          style: TextStyle(color: AppColors.onAccent, fontWeight: FontWeight.w700),
        ),
        backgroundColor: AppColors.accent,
        elevation: 5,
        shape: StadiumBorder(),
      ),
    );
  }

  Widget _attentionBanner(int count) => Material(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _filter = 'Needs Attention'),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.error_outline_rounded, color: AppColors.danger),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '$count certificate${count == 1 ? '' : 's'} need${count == 1 ? 's' : ''} your attention',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: AppColors.danger),
              ],
            ),
          ),
        ),
      );
  Widget _filterChip(String label, int count) {
    final selected = _filter == label;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => setState(() => _filter = label),
        child: AnimatedContainer(
          duration: Duration(milliseconds: 160),
          padding: EdgeInsets.fromLTRB(13, 8, 9, 8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.accent
                : AppColors.surface.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.border,
            ),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label,
                style: TextStyle(
                    color: selected
                        ? AppColors.onAccent
                        : AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
            SizedBox(width: 7),
            Container(
              constraints: BoxConstraints(minWidth: 20, minHeight: 20),
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.56)
                    : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('$count',
                  style: TextStyle(
                      color: selected
                          ? AppColors.onAccent
                          : AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _section(String title, List<Certificate> certificates, Color marker) {
    if (certificates.isEmpty) return SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 8, bottom: 8),
          child: Row(
            children: [
              Container(
                width: 5,
                height: 18,
                decoration: BoxDecoration(
                    color: marker, borderRadius: BorderRadius.circular(99)),
              ),
              SizedBox(width: 8),
              Text(title,
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700)),
              SizedBox(width: 7),
              CircleAvatar(
                radius: 10,
                backgroundColor: AppColors.surfaceVariant,
                child: Text('${certificates.length}',
                    style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
        ...certificates.map(_certificateCard),
      ],
    );
  }

  Widget _certificateCard(Certificate certificate) {
    final attention = _needsAttention(certificate);
    final pending = _isPending(certificate);
    final statusColor = attention
        ? AppColors.danger
        : pending
            ? AppColors.textSecondary
            : AppColors.autoApprovedFg;
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Card(
        color: attention
            ? AppColors.dangerSoft
            : AppColors.surfaceElevated.withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: attention
                ? AppColors.danger.withValues(alpha: 0.18)
                : AppColors.whiteBorder,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openDetail(certificate),
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: attention
                            ? AppColors.dangerSoft
                            : pending
                            ? AppColors.surfaceVariant
                                : AppColors.accentSoft,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        attention
                            ? Icons.assignment_late_outlined
                            : pending
                                ? Icons.pending_actions_rounded
                                : Icons.verified_user_outlined,
                        color: statusColor,
                        size: 21,
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(certificate.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700)),
                          SizedBox(height: 3),
                          Text(
                            '${certificate.activityType} ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â· ${_formatDate(certificate.uploadDate)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 6),
                    StatusChip(status: certificate.status, fontSize: 11),
                  ],
                ),
                if (attention) ...[
                  SizedBox(height: 12),
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.dangerSoft,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                          color: AppColors.danger.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          Icon(Icons.error_outline_rounded,
                              color: AppColors.danger, size: 17),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              certificate.flagReason ??
                                  certificate.rejectReason ??
                                  'Details need review',
                              style: TextStyle(
                                  color: AppColors.danger,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                        ]),
                        SizedBox(height: 4),
                        Text(
                          'Certificate details need review before points can be credited.',
                          style: TextStyle(
                              color: AppColors.danger, fontSize: 12),
                        ),
                        SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: () => _openDetail(certificate),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: AppColors.onAccent,
                            minimumSize: Size.fromHeight(38),
                            shape: StadiumBorder(),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Fix Activity Details',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700)),
                              SizedBox(width: 8),
                              CircleAvatar(
                                radius: 10,
                                backgroundColor: AppColors.accent,
                                child: Icon(Icons.arrow_forward_rounded,
                                    color: AppColors.onAccent, size: 14),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (pending) ...[
                  SizedBox(height: 12),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                    decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [
                      Icon(Icons.schedule_rounded,
                          color: AppColors.autoApprovedFg, size: 16),
                      SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'In advisor review queue ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â· Turnaround usually 3ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡Ãƒâ€šÃ‚Â¬ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã¢â‚¬Å“5 days',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 11),
                        ),
                      ),
                    ]),
                  ),
                ] else ...[
                  SizedBox(height: 10),
                  Row(children: [
                    Icon(Icons.add_circle_outline_rounded,
                        color: AppColors.autoApprovedFg, size: 17),
                    SizedBox(width: 6),
                    Text('+${certificate.pointsAwarded} pts credited to transcript',
                        style: TextStyle(
                            color: Color(0xFF006B3C),
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                    Spacer(),
                    IconButton(
                      onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text('Certificate share link copied (Mock).')),
                      ),
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.share_outlined, size: 18),
                    ),
                  ]),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _guidelinesCard() => Container(
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.menu_book_rounded,
                color: AppColors.accentDark,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Activity guidelines',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Point rules and requirements',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Guidelines PDF is not connected in this prototype.'),
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.accentDark,
                side: BorderSide(color: AppColors.border),
                padding: EdgeInsets.symmetric(horizontal: 10),
              ),
              icon: Icon(Icons.download_outlined, size: 16),
              label: Text('PDF'),
            ),
          ],
        ),
      );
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

  Future<void> _openDetail(Certificate certificate) async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => CertificateDetailScreen(certificate: certificate)));
    if (mounted) setState(() {});
  }

  Future<void> _openUpload() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => UploadScreen(student: widget.student)));
    if (mounted) setState(() {});
  }
}
