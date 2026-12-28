import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';

import '../../data/mock_data.dart';
import '../../backend/supabase_config.dart';
import '../../modules/claims/supabase_credix_repository.dart';
import '../../models/certificate.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/section_header.dart';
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
  List<Certificate>? _liveCertificates;
  Map<String, dynamic>? _assignedAdvisor;
  bool _advisorLookupSucceeded = false;
  Object? _loadError;
  bool _loading = false;
  final _repository = SupabaseConfig.isConfigured
      ? SupabaseCredixRepository()
      : null;

  @override
  void initState() {
    super.initState();
    if (_repository != null) _reload();
  }

  Future<void> _reload() async {
    if (_repository == null) return;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final records = await _repository.studentCertificates();
      Map<String, dynamic>? assignedAdvisor;
      var advisorLookupSucceeded = false;
      try {
        assignedAdvisor = await _repository.studentAssignedAdvisor();
        advisorLookupSucceeded = true;
      } catch (_) {
        // Certificate history remains usable if the assignment lookup fails.
      }
      if (mounted) {
        setState(() {
          _liveCertificates = records;
          _assignedAdvisor = assignedAdvisor;
          _advisorLookupSucceeded = advisorLookupSucceeded;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _loadError = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Certificate> get _certificates =>
      _repository == null
          ? getStudentCertificates(widget.student.id)
          : (_liveCertificates ?? const []);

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
    if (_repository != null && _liveCertificates == null && _loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_repository != null && _loadError != null && _liveCertificates == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Could not load your certificates.'),
              const SizedBox(height: 12),
              FilledButton(onPressed: _reload, child: const Text('Try again')),
            ]),
          ),
        ),
      );
    }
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
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.pagePadding,
                AppSpacing.sm,
                AppSpacing.pagePadding,
                96,
              ),
              children: [
                ScreenHeader(title: 'Certificates'),
                if (_repository != null && _advisorLookupSucceeded) ...[
                  _advisorCard(),
                  SizedBox(height: AppSpacing.md),
                ],
                if (attention.isNotEmpty) ...[
                  _attentionBanner(attention.length),
                  SizedBox(height: AppSpacing.md),
                ],
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.only(right: AppSpacing.pagePadding),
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
                  _section('In progress', pending, AppColors.warning),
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
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openUpload,
        icon: Icon(Icons.add),
        label: Text('Upload Certificate'),
      ),
    );
  }

  Widget _advisorCard() {
    final assignment = _assignedAdvisor;
    final assigned = assignment?['assigned'] == true;
    final advisor = assignment?['advisor'] is Map
        ? Map<String, dynamic>.from(assignment!['advisor'] as Map)
        : const <String, dynamic>{};
    final name = advisor['display_name'] as String?;
    final email = advisor['email'] as String?;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(
          assigned ? Icons.support_agent_rounded : Icons.person_search_rounded,
          color: AppColors.accent,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              assigned ? 'Your Faculty Advisor' : 'No Faculty Advisor assigned',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              assigned
                  ? [if (name?.isNotEmpty == true) name, if (email?.isNotEmpty == true) email]
                      .join('\n')
                  : 'Ask your department administrator to link your account to an FA. Your pending certificates will appear in their review queue after assignment.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ]),
        ),
      ]),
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
                        ? AppColors.chipSelectedText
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
                          ? AppColors.chipSelectedText
                          : AppColors.textSecondary,
                      fontSize: 12,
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
          child: SectionHeader(
            title: title,
            color: marker,
            trailing: CircleAvatar(
              radius: 12,
              backgroundColor: marker.withValues(alpha: 0.13),
              child: Text('${certificates.length}', style: TextStyle(color: marker, fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
        ...certificates.map(_certificateCard),
      ],
    );
  }

  Widget _certificateCard(Certificate certificate) {
    final attention = _needsAttention(certificate);
    final pending = _isPending(certificate);
    final groupColor = switch (certificate.group) {
      ActivityGroup.groupI => AppColors.groupI,
      ActivityGroup.groupII => AppColors.groupII,
      ActivityGroup.groupIII => AppColors.groupIII,
    };
    final statusColor = attention
        ? AppColors.danger
        : pending
            ? AppColors.warning
            : groupColor;
    final cardColor = attention
        ? AppColors.surface
        : Color.lerp(AppColors.surfaceElevated, statusColor, 0.055)!;
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        color: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: attention
                ? AppColors.border
                : statusColor.withValues(alpha: 0.22),
          ),
        ),
        child: Stack(
          children: [
            InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openDetail(certificate),
          child: Padding(
            padding: EdgeInsets.only(
              left: attention ? 18 : 14,
              top: 14,
              right: 14,
              bottom: 14,
            ),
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
                            ? AppColors.surfaceVariant
                            : statusColor.withValues(alpha: 0.13),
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
                            '${certificate.activityType} \u2022 ${_formatDate(certificate.uploadDate)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 6),
                    StatusChip(status: certificate.status, fontSize: 12),
                  ],
                ),
                if (attention) ...[
                  SizedBox(height: 12),
                  Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(color: AppColors.statusFlaggedLightSurface, borderRadius: BorderRadius.circular(8)),
                        child: Row(children: [
                          Icon(Icons.error_outline_rounded, color: AppColors.statusFlaggedFg, size: 17),
                          const SizedBox(width: 6),
                          Expanded(child: Text(certificate.flagReason ?? certificate.rejectReason ?? 'Details need review', style: TextStyle(color: AppColors.statusFlaggedFg, fontSize: 13, fontWeight: FontWeight.w600))),
                        ]),
                      ),
                      if (certificate.status == CertificateStatus.rejected) ...[
                        const SizedBox(height: 8),
                        Text('Attempt ${certificate.reuploadAttempts} of 3', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                      ],
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: certificate.status == CertificateStatus.rejected && certificate.reuploadAttempts >= 3 ? null : () => _openDetail(certificate),
                          icon: Icon(certificate.status == CertificateStatus.rejected ? Icons.refresh_rounded : Icons.edit_outlined),
                          label: Text(certificate.status == CertificateStatus.rejected ? 'Re-upload' : 'Fix Activity Details'),
                        ),
                      ),
                    ]),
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
                          'In advisor review queue \u2022 Turnaround usually 3-5 days',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 12),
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
                            color: AppColors.autoApprovedFg,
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
            if (attention)
              Positioned(
                left: 2,
                top: 8,
                bottom: 8,
                child: Container(
                  width: 4,
                  decoration: BoxDecoration(
                    color: AppColors.statusFlaggedFg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _guidelinesCard() => Container(
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color.lerp(AppColors.surfaceVariant, AppColors.groupII, 0.12)!,
              AppColors.surfaceVariant,
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.groupII.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.groupII.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.menu_book_rounded, color: AppColors.groupII),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Rules Set', style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  )),
                  SizedBox(height: 2),
                  Text('Official activity rules and requirements',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: _downloadRulesSet,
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

  Future<void> _downloadRulesSet() async {
    try {
      final data = await rootBundle.load('Rules set.pdf');
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      final uri = await FilePicker.saveFile(
        fileName: 'Rules set.pdf',
        bytes: bytes,
        mimeType: 'application/pdf',
        dialogTitle: 'Save Rules Set PDF',
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (uri == null || !mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Rules set.pdf was saved.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save Rules set.pdf.')),
      );
    }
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

  Future<void> _openDetail(Certificate certificate) async {
    final submitted = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => CertificateDetailScreen(
              certificate: certificate,
              student: widget.student,
            )));
    if (!mounted) return;
    if (submitted == true && _repository != null) {
      await _reload();
    } else {
      setState(() {});
    }
  }

  Future<void> _openUpload() async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => UploadScreen(student: widget.student)),
    );
    if (!mounted) return;
    if (submitted == true && _repository != null) {
      await _reload();
    } else {
      setState(() {});
    }
  }
}
