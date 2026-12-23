import 'package:flutter/material.dart';

import '../../backend/supabase_config.dart';
import '../../data/mock_data.dart';
import '../../models/certificate.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/screen_header.dart';
import '../../modules/claims/supabase_credix_repository.dart';
import 'live_review_screen.dart';
import 'review_screen.dart';

class ReviewQueueTab extends StatefulWidget {
  final VoidCallback onQueueChanged;

  const ReviewQueueTab({super.key, required this.onQueueChanged});

  @override
  State<ReviewQueueTab> createState() => _ReviewQueueTabState();
}

class _ReviewQueueTabState extends State<ReviewQueueTab> {
  String _filter = 'All';
  final _repository = SupabaseConfig.isConfigured
      ? SupabaseCredixRepository()
      : null;
  late Future<List<ReviewQueueRecord>> _liveQueue;

  @override
  void initState() {
    super.initState();
    if (_repository != null) _liveQueue = _repository.advisorReviewQueue();
  }

  Future<void> _reloadLiveQueue() async {
    if (_repository == null) return;
    setState(() {
      _liveQueue = _repository.advisorReviewQueue();
    });
    try {
      await _liveQueue;
    } catch (_) {
      // FutureBuilder shows the error and retry action.
    }
  }

  List<Certificate> get _activeItems => kMockCertificates.where((certificate) =>
      certificate.status == CertificateStatus.pending ||
      certificate.status == CertificateStatus.flagged ||
      certificate.status == CertificateStatus.autoApproved).toList();

  int _count(String filter) => switch (filter) {
        'Flagged' => kMockCertificates.where((c) => c.status == CertificateStatus.flagged).length,
        'Pending' => kMockCertificates.where((c) => c.status == CertificateStatus.pending).length,
        'Auto-passed' => kMockCertificates.where((c) => c.status == CertificateStatus.autoApproved).length,
        'Reviewed' => kMockCertificates.where((c) => c.status == CertificateStatus.reviewed || c.status == CertificateStatus.rejected).length,
        _ => _activeItems.length,
      };

  List<Certificate> get _visibleItems {
    final items = switch (_filter) {
      'Flagged' => kMockCertificates.where((c) => c.status == CertificateStatus.flagged).toList(),
      'Pending' => kMockCertificates.where((c) => c.status == CertificateStatus.pending).toList(),
      'Auto-passed' => kMockCertificates.where((c) => c.status == CertificateStatus.autoApproved).toList(),
      'Reviewed' => kMockCertificates.where((c) => c.status == CertificateStatus.reviewed || c.status == CertificateStatus.rejected).toList(),
      _ => _activeItems,
    };
    items.sort((a, b) {
      final aFlagged = a.status == CertificateStatus.flagged;
      final bFlagged = b.status == CertificateStatus.flagged;
      if (aFlagged != bFlagged) return aFlagged ? -1 : 1;
      return a.uploadDate.compareTo(b.uploadDate);
    });
    return items;
  }

  @override
  Widget build(BuildContext context) {
    if (_repository != null) return _buildLiveQueue();
    final pending = _count('Pending');
    final flagged = _count('Flagged');
    final autoPassed = _count('Auto-passed');
    final visible = _visibleItems;
    const filters = ['All', 'Flagged', 'Pending', 'Auto-passed', 'Reviewed'];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.lg),
          children: [
            ScreenHeader(title: 'Review queue'),
            SizedBox(height: AppSpacing.sm),
            Row(children: [
              Expanded(child: _StatTile(value: '$flagged', label: 'Flagged', icon: Icons.flag_outlined, color: AppColors.error, onTap: () => setState(() => _filter = 'Flagged'))),
              SizedBox(width: AppSpacing.sm),
              Expanded(child: _StatTile(value: '$pending', label: 'Pending', icon: Icons.hourglass_top_rounded, color: AppColors.warning, onTap: () => setState(() => _filter = 'Pending'))),
              SizedBox(width: AppSpacing.sm),
              Expanded(child: _StatTile(value: '$autoPassed', label: 'Auto-passed', icon: Icons.verified_outlined, color: AppColors.autoApprovedFg, onTap: () => setState(() => _filter = 'Auto-passed'))),
            ]),
            SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.only(right: AppSpacing.pagePadding),
                children: [
                  for (var i = 0; i < filters.length; i++) ...[
                    _filterChip(filters[i]),
                    if (i != filters.length - 1) SizedBox(width: AppSpacing.sm),
                  ],
                ],
              ),
            ),
            SizedBox(height: AppSpacing.md),
            if (visible.isEmpty)
              EmptyState(icon: Icons.task_alt_rounded, title: "You're all caught up", subtitle: 'There are no items in this view.')
            else
              ...visible.map((certificate) => _reviewCard(context, certificate)),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveQueue() => Scaffold(
        body: SafeArea(
          bottom: false,
          child: FutureBuilder<List<ReviewQueueRecord>>(
            future: _liveQueue,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Could not load your review queue.'),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _reloadLiveQueue, child: const Text('Try again')),
                  ]),
                ));
              }
              final records = snapshot.data ?? const <ReviewQueueRecord>[];
              final flagged = records.where((item) => item.certificate.status == CertificateStatus.flagged).length;
              final pending = records.length - flagged;
              final visible = switch (_filter) {
                'Flagged' => records.where((item) => item.certificate.status == CertificateStatus.flagged).toList(),
                'Pending' => records.where((item) => item.certificate.status != CertificateStatus.flagged).toList(),
                _ => records,
              };
              return RefreshIndicator(
                onRefresh: _reloadLiveQueue,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.lg),
                  children: [
                    ScreenHeader(title: 'Review queue', eyebrow: 'ADVISOR / ACTIVITY POINTS'),
                    const SizedBox(height: AppSpacing.sm),
                    Row(children: [
                      Expanded(child: _StatTile(value: '$pending', label: 'Pending', icon: Icons.hourglass_top_rounded, color: AppColors.warning, onTap: () => setState(() => _filter = 'Pending'))),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: _StatTile(value: '$flagged', label: 'Flagged', icon: Icons.flag_outlined, color: AppColors.error, onTap: () => setState(() => _filter = 'Flagged'))),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: _StatTile(value: '${records.length}', label: 'Waiting', icon: Icons.rate_review_outlined, color: AppColors.accentDark, onTap: () => setState(() => _filter = 'All'))),
                    ]),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(height: 38, child: ListView(scrollDirection: Axis.horizontal, children: [
                      for (final label in ['All', 'Flagged', 'Pending']) ...[
                        _liveFilterChip(label, label == 'All' ? records.length : label == 'Flagged' ? flagged : pending),
                        if (label != 'Pending') const SizedBox(width: AppSpacing.sm),
                      ],
                    ])),
                    const SizedBox(height: AppSpacing.md),
                    if (visible.isEmpty)
                      const EmptyState(icon: Icons.task_alt_rounded, title: 'You\'re all caught up', subtitle: 'There are no submissions waiting for review.')
                    else
                      ...visible.map(_liveReviewCard),
                  ],
                ),
              );
            },
          ),
        ),
      );

  Widget _liveReviewCard(ReviewQueueRecord record) {
    final certificate = record.certificate;
    final flagged = certificate.status == CertificateStatus.flagged;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          onTap: () async {
          final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(
            builder: (_) => LiveReviewScreen(record: record, repository: _repository!),
          ));
          if (changed == true && mounted) {
            await _reloadLiveQueue();
            widget.onQueueChanged();
          }
          },
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CircleAvatar(radius: 17, backgroundColor: AppColors.surfaceVariant, child: Text(record.studentName.isEmpty ? '?' : record.studentName.split(' ').map((part) => part.isEmpty ? '' : part[0]).take(2).join().toUpperCase(), style: TextStyle(color: AppColors.textSecondary, fontSize: 10, fontWeight: FontWeight.w700))),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(record.studentName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                  Text(record.rollNumber, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.textSecondary, fontSize: 10)),
                ])),
                _liveStatusPill(flagged ? 'Flagged' : 'Pending', flagged ? AppColors.flaggedFg : AppColors.statusPendingFg, flagged ? AppColors.flaggedBg : AppColors.statusPendingBg),
              ]),
              const SizedBox(height: AppSpacing.md),
              Text(certificate.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: AppSpacing.xs),
              Text('${certificate.activityType} · ${_formatDate(certificate.uploadDate)}', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
              if (flagged) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 7), decoration: BoxDecoration(color: AppColors.flaggedBg, borderRadius: BorderRadius.circular(8)), child: Text(certificate.flagReason ?? 'Needs review', style: TextStyle(color: AppColors.flaggedFg, fontSize: 11, fontWeight: FontWeight.w600))),
              ],
              const SizedBox(height: AppSpacing.sm),
              Row(children: [Icon(Icons.fact_check_outlined, color: AppColors.accentDark, size: 15), const SizedBox(width: 5), Text('Review activity and document', style: TextStyle(color: AppColors.accentDark, fontSize: 11, fontWeight: FontWeight.w600)), const Spacer(), Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary, size: 18)]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _liveStatusPill(String label, Color foreground, Color background) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(99)),
        child: Text(label, style: TextStyle(color: foreground, fontSize: 10, fontWeight: FontWeight.w700)),
      );

  Widget _liveFilterChip(String label, int count) {
    final selected = _filter == label;
    return ChoiceChip(
      label: Text('$label $count'), selected: selected,
      onSelected: (_) => setState(() => _filter = label),
      showCheckmark: false, selectedColor: AppColors.textPrimary,
      backgroundColor: AppColors.surfaceVariant, side: BorderSide.none,
      labelStyle: TextStyle(color: selected ? Colors.white : AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
    );
  }

  Widget _filterChip(String label) {
    final selected = _filter == label;
    return ChoiceChip(
      label: Text('$label ${_count(label)}'),
      selected: selected,
      onSelected: (_) => setState(() => _filter = label),
      showCheckmark: false,
      selectedColor: AppColors.accent,
      backgroundColor: AppColors.surfaceVariant,
      side: BorderSide(color: AppColors.border, width: 1),
      labelStyle: TextStyle(color: selected ? AppColors.chipSelectedText : AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
    );
  }

  Widget _reviewCard(BuildContext context, Certificate certificate) {
    final student = getStudentById(certificate.studentId);
    final flagged = certificate.status == CertificateStatus.flagged;
    final pending = certificate.status == CertificateStatus.pending;
    final rejected = certificate.status == CertificateStatus.rejected;
    final approved = certificate.status == CertificateStatus.autoApproved || certificate.status == CertificateStatus.reviewed;
    final status = flagged ? 'Flagged' : pending ? 'Pending' : rejected ? 'Rejected' : approved ? 'Approved' : 'Reviewed';
    final foreground = flagged ? AppColors.flaggedFg : pending ? AppColors.statusPendingFg : rejected ? AppColors.statusRejectedFg : AppColors.statusAutoApprovedFg;
    final background = flagged ? AppColors.flaggedBg : pending ? AppColors.statusPendingBg : rejected ? AppColors.statusRejectedBg : AppColors.statusAutoApprovedBg;
    final reasonType = certificate.reasonType ?? (approved ? 'none detected' : 'review required');

    return Padding(
      padding: EdgeInsets.only(bottom: AppSpacing.sm),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          onTap: () => _openReview(context, certificate),
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CircleAvatar(radius: 20, backgroundColor: AppColors.surfaceVariant, child: Text((student?.name ?? '?').split(' ').map((part) => part.isEmpty ? '' : part[0]).take(2).join().toUpperCase(), style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w700))),
                SizedBox(width: AppSpacing.sm),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(student?.name ?? 'Unknown student', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                  Text('${student?.rollNo ?? '-'} \u2022 ${student?.batch ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ])),
                _statusPill(status, foreground, background),
              ]),
              SizedBox(height: AppSpacing.sm),
              Text(certificate.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
              SizedBox(height: AppSpacing.xs),
              Text('${certificate.activityType} \u2022 ${activityGroupLabel(certificate.group)} \u2022 ${_formatDate(certificate.uploadDate)}', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              SizedBox(height: AppSpacing.sm),
              Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.xs, children: [
                _detailPill('Confidence ${certificate.confidencePercent}%, auto-approve at 80%'),
                _detailPill('Reason: $reasonType'),
              ]),
              SizedBox(height: AppSpacing.sm),
              Row(children: [
                Expanded(child: Text(flagged ? (certificate.flagReason ?? 'Needs review') : approved ? 'Approved automatically' : rejected ? (certificate.rejectReason ?? 'Rejected') : 'Awaiting advisor review', style: TextStyle(color: flagged || rejected ? foreground : AppColors.textSecondary, fontSize: 13))),
                Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary, size: 28),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _detailPill(String text) => Container(
        padding: EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
      );

  Widget _statusPill(String label, Color foreground, Color background) => Container(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(99)),
        child: Text(label, style: TextStyle(color: foreground, fontSize: 12, fontWeight: FontWeight.w700)),
      );

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _openReview(BuildContext context, Certificate certificate) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReviewScreen(certificate: certificate, studentName: getStudentById(certificate.studentId)?.name ?? 'Unknown', onAction: widget.onQueueChanged)));
    if (mounted) setState(() {});
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _StatTile({required this.value, required this.label, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.sm),
            child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Icon(icon, size: 18, color: color),
              SizedBox(height: AppSpacing.sm),
              Text(value, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textPrimary, fontSize: 22, fontWeight: FontWeight.w800)),
              Text(label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ]),
          ),
        ),
      );
}
