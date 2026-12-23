import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../backend/supabase_config.dart';
import '../../data/mock_data.dart';
import '../../models/certificate.dart';
import '../../modules/claims/supabase_credix_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/section_header.dart';

class ExportTab extends StatefulWidget {
  final VoidCallback onOpenQueue;

  const ExportTab({super.key, required this.onOpenQueue});

  @override
  State<ExportTab> createState() => _ExportTabState();
}

class _ExportTabState extends State<ExportTab> {
  final SupabaseCredixRepository? _repository =
      SupabaseConfig.isConfigured ? SupabaseCredixRepository() : null;
  bool _syncing = false;
  bool _exporting = false;
  DateTime? _lastSyncedAt;
  late Future<List<Map<String, dynamic>>> _liveRoster;

  @override
  void initState() {
    super.initState();
    if (_repository != null) _liveRoster = _loadLiveRoster();
  }

  int get _eligible => kMockStudents
      .where(
          (student) => getStudentPoints(student.id) >= kTotalPointsRequirement)
      .length;
  int get _totalPoints => kMockStudents.fold(
      0, (sum, student) => sum + getStudentPoints(student.id));
  int get _pending => kMockCertificates
      .where((certificate) =>
          certificate.status == CertificateStatus.pending ||
          certificate.status == CertificateStatus.flagged)
      .length;
  double get _average =>
      kMockStudents.isEmpty ? 0 : _totalPoints / kMockStudents.length;

  void _exportRoster() {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Batch roster export prepared (demo).')));
  }

  Future<void> _syncPortal() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm points sync'),
        content: Text(
            'Sync ${kMockStudents.length} students, $_totalPoints points? $_pending items still in review.\n\nItems still in review will not be included.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Sync points')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _syncing = true);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() {
      _syncing = false;
      _lastSyncedAt = DateTime.now();
    });
  }

  String _formatSyncTime(DateTime value) {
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
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final suffix = value.hour >= 12 ? 'PM' : 'AM';
    return 'Last synced ${value.day} ${months[value.month - 1]}, $hour:$minute $suffix';
  }

  Future<List<Map<String, dynamic>>> _loadLiveRoster() async {
    final repository = _repository!;
    const pageSize = 100;
    final rows = <Map<String, dynamic>>[];
    var offset = 0;
    while (true) {
      final page = await repository.advisorRoster(
        limit: pageSize,
        offset: offset,
      );
      rows.addAll(page);
      if (page.length < pageSize) break;
      offset += page.length;
    }
    return rows;
  }

  void _refreshLiveRoster() {
    if (_repository == null) return;
    setState(() {
      _liveRoster = _loadLiveRoster();
    });
  }

  Future<void> _exportLiveRoster(List<Map<String, dynamic>> rows) async {
    if (_exporting) return;
    if (rows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('There are no assigned students to export.')),
      );
      return;
    }

    setState(() => _exporting = true);
    try {
      final workbook = Excel.createExcel();
      final sheet = workbook['Advisor roster'];
      sheet.appendRow([
        TextCellValue('Student name'),
        TextCellValue('Roll number'),
        TextCellValue('Department'),
        TextCellValue('Entry type'),
        TextCellValue('Batch start year'),
        TextCellValue('Batch end year'),
        TextCellValue('Points'),
        TextCellValue('Point cap'),
      ]);
      for (final row in rows) {
        final cap = row['total_cap'];
        sheet.appendRow([
          TextCellValue(_text(row['display_name'])),
          TextCellValue(_text(row['roll_number'])),
          TextCellValue(_text(row['department'])),
          TextCellValue(_text(row['entry_type'])),
          _numberCell(row['batch_start_year']),
          _numberCell(row['batch_end_year']),
          _numberCell(row['points']),
          cap == null ? TextCellValue('') : _numberCell(cap),
        ]);
      }
      final defaultSheet = workbook.getDefaultSheet();
      if (defaultSheet != null && defaultSheet != 'Advisor roster') {
        workbook.delete(defaultSheet);
      }
      workbook.setDefaultSheet('Advisor roster');

      final bytes = workbook.encode();
      if (bytes == null || bytes.isEmpty) {
        throw StateError('The spreadsheet could not be created.');
      }
      final today = DateTime.now();
      final date = '${today.year}${today.month.toString().padLeft(2, '0')}'
          '${today.day.toString().padLeft(2, '0')}';
      final saved = await FilePicker.saveFile(
        fileName: 'credix-advisor-roster-$date.xlsx',
        bytes: Uint8List.fromList(bytes),
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      if (!mounted || saved == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Advisor roster spreadsheet saved.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export the roster: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  String _text(dynamic value) => value?.toString() ?? '';

  IntCellValue _numberCell(dynamic value) =>
      IntCellValue(value is num ? value.toInt() : int.tryParse('$value') ?? 0);

  @override
  Widget build(BuildContext context) =>
      _repository == null ? _buildDemo() : _buildLive();

  Widget _buildDemo() {
    final total = kMockStudents.length;
    final groupAverages = [
      for (final group in ActivityGroup.values)
        kMockStudents.isEmpty
            ? 0.0
            : kMockStudents.fold<int>(0,
                    (sum, student) => sum + getGroupPoints(student.id, group)) /
                kMockStudents.length,
    ];
    final groupColors = [
      AppColors.groupI,
      AppColors.groupII,
      AppColors.groupIII
    ];
    final attention = kMockStudents
        .where((student) => getStudentPoints(student.id) == 0)
        .toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(AppSpacing.pagePadding, AppSpacing.sm,
              AppSpacing.pagePadding, AppSpacing.lg),
          children: [
            ScreenHeader(title: 'Analytics', eyebrow: 'ADVISOR / INSIGHTS'),
            SizedBox(height: AppSpacing.xs),
            Text('120 points required over 4 years',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            SizedBox(height: AppSpacing.sm),
            Row(children: [
              Expanded(
                  child: _MetricCard(
                      label: 'Points awarded',
                      value: '$_totalPoints',
                      icon: Icons.stars_rounded,
                      tint: AppColors.buttonPrimaryStrong,
                      caption: 'Across this roster')),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                  child: _MetricCard(
                      label: 'Class average',
                      value: _average.toStringAsFixed(1),
                      icon: Icons.insights_rounded,
                      tint: AppColors.buttonPrimaryStrong,
                      caption: 'Points per student')),
            ]),
            SizedBox(height: AppSpacing.sm),
            Row(children: [
              Expanded(
                  child: _MetricCard(
                      label: 'In review',
                      value: '$_pending',
                      icon: Icons.pending_actions_rounded,
                      tint: AppColors.buttonPrimaryStrong,
                      caption: 'Pending or flagged',
                      onTap: widget.onOpenQueue)),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                  child: _MetricCard(
                      label: 'Requirement met',
                      value: '$_eligible / $total',
                      icon: Icons.verified_rounded,
                      tint: AppColors.buttonPrimaryStrong,
                      caption: 'Required: 120 pts')),
            ]),
            SizedBox(height: AppSpacing.lg),
            SectionHeader(
                title: 'Attention required',
                trailing: Text('${attention.length}',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 13))),
            SizedBox(height: AppSpacing.xs),
            Text('Students with no awarded points recorded yet',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            SizedBox(height: AppSpacing.sm),
            if (attention.isEmpty)
              Card(
                  child: Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: Row(children: [
                        Icon(Icons.check_circle_outline_rounded,
                            color: AppColors.autoApprovedFg, size: 18),
                        SizedBox(width: AppSpacing.sm),
                        Expanded(
                            child: Text(
                                'Everyone has at least some points recorded.',
                                style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13)))
                      ])))
            else
              Card(
                  child: Column(children: [
                for (var index = 0; index < attention.length; index++) ...[
                  ListTile(
                    leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.surfaceVariant,
                        child: Text(
                            attention[index]
                                .name
                                .split(' ')
                                .map((part) => part.isEmpty ? '' : part[0])
                                .take(2)
                                .join()
                                .toUpperCase(),
                            style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700))),
                    title: Text(attention[index].name,
                        style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    subtitle: Text(attention[index].rollNo,
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 12)),
                    trailing: Text('0 pts',
                        style: TextStyle(
                            color: AppColors.warning,
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                  ),
                  if (index < attention.length - 1)
                    Divider(height: 1, indent: 54),
                ],
              ])),
            SizedBox(height: AppSpacing.lg),
            SectionHeader(title: 'Average points by group'),
            SizedBox(height: AppSpacing.xs),
            Text(
                'Average awarded points per student, capped at 40 in each group',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            SizedBox(height: AppSpacing.sm),
            Card(
                child: Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Column(children: [
                      for (var index = 0;
                          index < groupAverages.length;
                          index++) ...[
                        _GroupProgress(
                            label: kActivityGroupNames[index],
                            points: groupAverages[index],
                            color: groupColors[index],
                            max: kPointsPerGroupCap),
                        if (index < groupAverages.length - 1)
                          SizedBox(height: AppSpacing.md),
                      ],
                    ]))),
            SizedBox(height: AppSpacing.lg),
            SectionHeader(title: 'Batch actions'),
            SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _exportRoster,
                icon: Icon(Icons.download_rounded, size: 18),
                label: Text('Export batch roster'),
              ),
            ),
            SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _syncing ? null : _syncPortal,
                icon: Icon(
                    _syncing
                        ? Icons.sync_rounded
                        : _lastSyncedAt != null
                            ? Icons.check_circle_outline_rounded
                            : Icons.cloud_upload_outlined,
                    size: 18),
                label: Text(_syncing
                    ? 'Simulating sync...'
                    : 'Simulate portal sync (demo)'),
              ),
            ),
            if (_pending > 0) ...[
              SizedBox(height: AppSpacing.sm),
              Text(
                  '$_pending items are still pending or flagged. Review them before syncing.',
                  style: TextStyle(
                      color: AppColors.statusPendingFg, fontSize: 13)),
            ],
            if (_lastSyncedAt != null) ...[
              SizedBox(height: AppSpacing.sm),
              Text(_formatSyncTime(_lastSyncedAt!),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppColors.autoApprovedFg,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLive() => Scaffold(
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.pagePadding,
              AppSpacing.sm,
              AppSpacing.pagePadding,
              AppSpacing.lg,
            ),
            children: [
              const ScreenHeader(
                title: 'Analytics',
                eyebrow: 'ADVISOR / INSIGHTS',
              ),
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Refresh analytics',
                  onPressed: _refreshLiveRoster,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Progress across students assigned to your account.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _liveRoster,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 56),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) {
                    return Card(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          children: [
                            const Text(
                                'Could not load the live advisor roster.'),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: _refreshLiveRoster,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Try again'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final rows = snapshot.data ?? <Map<String, dynamic>>[];
                  return _liveRosterSummary(rows);
                },
              ),
            ],
          ),
        ),
      );

  Widget _liveRosterSummary(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child:
              Text('No active students are assigned to your advisor account.'),
        ),
      );
    }

    final totalPoints = rows.fold<int>(
      0,
      (sum, row) => sum + _asInt(row['points']),
    );
    final average = totalPoints / rows.length;
    final capsConfigured = rows.every((row) => _asInt(row['total_cap']) > 0);
    final atCap = capsConfigured
        ? rows
            .where((row) => _asInt(row['points']) >= _asInt(row['total_cap']))
            .length
        : null;
    final attention =
        rows.where((row) => _asInt(row['points']) == 0).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: 'Roster overview'),
        SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Assigned students',
                value: '${rows.length}',
                icon: Icons.groups_rounded,
                tint: AppColors.buttonPrimaryStrong,
                caption: 'Active advisor assignments',
              ),
            ),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _MetricCard(
                label: 'Points awarded',
                value: '$totalPoints',
                icon: Icons.stars_rounded,
                tint: AppColors.buttonPrimaryStrong,
                caption: 'Across this roster',
              ),
            ),
          ],
        ),
        SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Class average',
                value: average.toStringAsFixed(1),
                icon: Icons.insights_rounded,
                tint: AppColors.buttonPrimaryStrong,
                caption: 'Points per student',
              ),
            ),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _MetricCard(
                label: 'At point cap',
                value: atCap == null ? '—' : '$atCap / ${rows.length}',
                icon: Icons.verified_rounded,
                tint: AppColors.buttonPrimaryStrong,
                caption: atCap == null
                    ? 'Configure an active cycle'
                    : 'Current cycle cap',
              ),
            ),
          ],
        ),
        SizedBox(height: AppSpacing.lg),
        SectionHeader(
          title: 'Attention required',
          trailing: Text(
            '${attention.length}',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ),
        SizedBox(height: AppSpacing.xs),
        Text(
          'Assigned students with no awarded points in the active cycle',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        SizedBox(height: AppSpacing.sm),
        if (attention.isEmpty)
          Card(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: const Text('Every assigned student has points recorded.'),
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (var index = 0; index < attention.length; index++) ...[
                  ListTile(
                    title: Text(_text(attention[index]['display_name'])),
                    subtitle: Text(_text(attention[index]['roll_number'])),
                    trailing: const Text('0 pts'),
                  ),
                  if (index < attention.length - 1)
                    const Divider(height: 1, indent: 16),
                ],
              ],
            ),
          ),
        SizedBox(height: AppSpacing.lg),
        SectionHeader(title: 'Batch actions'),
        SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _exporting ? null : () => _exportLiveRoster(rows),
            icon: _exporting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_rounded, size: 18),
            label: Text(_exporting
                ? 'Preparing spreadsheet...'
                : 'Export batch roster'),
          ),
        ),
        SizedBox(height: AppSpacing.sm),
        Card(
          child: ListTile(
            leading: const Icon(Icons.cloud_off_outlined),
            title: const Text('Academic portal sync is not configured'),
            subtitle: const Text(
              'Approved points remain in the waiting queue. No points have been sent.',
            ),
          ),
        ),
      ],
    );
  }

  int _asInt(dynamic value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color tint;
  final VoidCallback? onTap;

  const _MetricCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.tint,
      required this.caption,
      this.onTap});

  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: tint, size: 18),
              SizedBox(height: AppSpacing.sm),
              Text(value,
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800)),
              Text(label,
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
              SizedBox(height: 2),
              Text(caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ]),
          ),
        ),
      );
}

class _GroupProgress extends StatelessWidget {
  final String label;
  final double points;
  final int max;
  final Color color;

  const _GroupProgress(
      {required this.label,
      required this.points,
      required this.max,
      required this.color});

  @override
  Widget build(BuildContext context) {
    final progress = max == 0 ? 0.0 : (points / max).clamp(0.0, 1.0);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child: Text(label,
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600))),
        Text('${points.toStringAsFixed(1)} / $max',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700)),
      ]),
      SizedBox(height: AppSpacing.xs),
      ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              color: color,
              backgroundColor: AppColors.surfaceVariant)),
    ]);
  }
}
