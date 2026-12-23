import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../modules/claims/supabase_credix_repository.dart';
import '../admin_theme.dart';
import '../data/supabase_admin_repository.dart';
import '../models/admin_user.dart';
import '../widgets/admin_card.dart';
import '../../screens/advisor/live_review_screen.dart';

class LiveAdminDataScreen extends StatefulWidget {
  const LiveAdminDataScreen({required this.section, required this.user, super.key});

  final String section;
  final AdminUser user;

  @override
  State<LiveAdminDataScreen> createState() => _LiveAdminDataScreenState();
}

class _LiveAdminDataScreenState extends State<LiveAdminDataScreen> {
  final _repository = SupabaseAdminRepository();
  final _claims = SupabaseCredixRepository();
  late Future<Map<String, dynamic>> _data;
  String _query = '';
  String _status = 'All statuses';
  bool _importingRoster = false;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<Map<String, dynamic>> _load() => switch (widget.section) {
        'Users' => _repository.roster(search: _query),
        'Submissions' => _repository.submissions(status: _status == 'All statuses' ? null : _status.toLowerCase()),
        'Audit Log' => _repository.auditLog(),
        'Rulebook' => _rules(),
        'Academic Year' => _cycles(),
        'Portal Sync' => _repository.portalSyncQueue(),
        _ => _repository.dashboardSummary(),
      };

  Future<Map<String, dynamic>> _rules() async =>
      {
        'rows': await _repository.activityRules(),
        'cycles': await _repository.academicCycles(),
      };

  Future<Map<String, dynamic>> _cycles() async =>
      {'rows': await _repository.academicCycles()};

  Future<void> _reload() async {
    setState(() {
      _data = _load();
    });
    try {
      await _data;
    } catch (_) {
      // The FutureBuilder displays the read error and retry action.
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Could not load ${widget.section.toLowerCase()}: ${snapshot.error}', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(onPressed: _reload, child: const Text('Try again')),
              ]),
            ));
          }
          final data = snapshot.data ?? const <String, dynamic>{};
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(padding: const EdgeInsets.all(24), children: [
              Row(children: [
                Expanded(child: Text(widget.section, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700))),
                if (widget.user.role == AdminRole.auditor) const StatusPill('READ ONLY', color: AdminColors.slate),
              ]),
              const SizedBox(height: 6),
              Text(widget.user.department, style: const TextStyle(color: AdminColors.muted, fontSize: 12)),
              const SizedBox(height: 16),
              switch (widget.section) {
                'Users' => _users(data),
                'Submissions' => _submissions(data),
                'Audit Log' => _audit(data),
                'Rulebook' => _rulebook(data),
                'Academic Year' => _academicCycles(data),
                'Portal Sync' => _portalSync(data),
                _ => _dashboard(data),
              },
            ]),
          );
        },
      );

  Widget _dashboard(Map<String, dynamic> data) {
    final departments = _rows(data);
    final students = _sum(departments, 'enrolled');
    final submissions = _sum(departments, 'submissions');
    final pending = _sum(departments, 'awaiting_review');
    final points = _sum(departments, 'awarded_points');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 12, runSpacing: 12, children: [
        _metric('Students', students),
        _metric('Submissions', submissions),
        _metric('Awaiting review', pending),
        _metric('Points awarded', points),
      ]),
      const SizedBox(height: 18),
      const Text('Department summary', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      if (departments.isEmpty) const AdminCard(child: Text('No department records are visible in your access scope.')),
      for (final row in departments)
        AdminCard(child: ListTile(
          title: Text(row['department_name'] as String? ?? 'Department'),
          subtitle: Text('${row['enrolled'] ?? 0} students · ${row['submissions'] ?? 0} submissions'),
          trailing: Text('${row['awaiting_review'] ?? 0} to review'),
        )),
      const SizedBox(height: 8),
      const Text('Counts follow your department access. Eligibility totals are not included until the cycle rules are configured.', style: TextStyle(color: AdminColors.muted, fontSize: 12)),
    ]);
  }

  Widget _users(Map<String, dynamic> data) {
    final rows = _rows(data);
    return Column(children: [
      Row(children: [
        Expanded(child: TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search people by name, email, or ID'),
          onChanged: (value) {
            _query = value;
            setState(() {
              _data = _load();
            });
          },
        )),
        if (widget.user.role.canEdit) ...[
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: _importingRoster ? null : _importRoster,
            icon: _importingRoster
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.upload_file_outlined),
            label: const Text('Import class list'),
          ),
        ],
      ]),
      const SizedBox(height: 12),
      Align(alignment: Alignment.centerLeft, child: Text('${data['total_count'] ?? rows.length} people in your access scope', style: const TextStyle(color: AdminColors.muted))),
      const SizedBox(height: 8),
      if (rows.isEmpty) const AdminCard(child: Text('No students found in your access scope.')),
      for (final row in rows)
        AdminCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ListTile(
          title: Text(row['display_name'] as String? ?? 'Account'),
          subtitle: Text('${row['account_role'] ?? ''}${row['admin_role'] == null ? '' : ' · ${row['admin_role']}'} · ${row['status'] ?? ''}\n${row['institutional_id'] ?? ''} · ${row['department'] ?? ''}\n${row['email'] ?? ''}${row['batch_start_year'] == null ? '' : ' · ${row['batch_start_year']}-${row['batch_end_year']}'}'),
          isThreeLine: true,
          trailing: row['account_role'] == 'student'
              ? Text('${row['points'] ?? 0} / ${row['total_cap'] ?? 0} pts')
              : null,
          ),
          if (row['account_role'] == 'student')
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
              child: Row(children: [
                Expanded(
                  child: Text(
                    'Faculty Advisor: ${row['assigned_advisor_name'] as String? ?? 'Not assigned'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AdminColors.muted),
                  ),
                ),
                if (widget.user.role.canEdit)
                  TextButton.icon(
                    onPressed: () => _manageAdvisor(row),
                    icon: const Icon(Icons.supervisor_account_outlined, size: 16),
                    label: const Text('Manage FA'),
                  ),
              ]),
            ),
        ])),
    ]);
  }

  Future<void> _manageAdvisor(Map<String, dynamic> student) async {
    final studentUserId = student['user_id'] as String?;
    if (studentUserId == null) return;

    try {
      final assignment = await _repository.studentAdvisorOptions(studentUserId);
      final advisors = ((assignment['advisors'] as List<dynamic>?) ?? const [])
          .map((advisor) => Map<String, dynamic>.from(advisor as Map))
          .toList();
      final current = assignment['current_advisor'] is Map
          ? Map<String, dynamic>.from(assignment['current_advisor'] as Map)
          : const <String, dynamic>{};
      final currentId = current['user_id'] as String?;
      var selectedId = advisors.any((advisor) => advisor['user_id'] == currentId)
          ? currentId!
          : '';

      final selected = await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Manage Faculty Advisor'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Student: ${assignment['student_name'] ?? student['display_name'] ?? 'Student'}'),
                if (current.isNotEmpty && current['active'] != true) ...[
                  const SizedBox(height: 8),
                  const Text('The current FA account is inactive. Choose an active FA or leave the student unassigned.'),
                ],
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedId,
                  decoration: const InputDecoration(labelText: 'Faculty Advisor'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('No advisor assigned')),
                    for (final advisor in advisors)
                      DropdownMenuItem(
                        value: advisor['user_id'] as String,
                        child: Text(
                          '${advisor['display_name'] ?? 'Faculty Advisor'}${advisor['email'] == null ? '' : ' · ${advisor['email']}'}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setDialogState(() => selectedId = value ?? ''),
                ),
                if (advisors.isEmpty) ...[
                  const SizedBox(height: 8),
                  const Text('There are no active Faculty Advisors in this department yet.'),
                ],
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, selectedId), child: const Text('Save assignment')),
            ],
          ),
        ),
      );
      if (selected == null) return;

      await _repository.setStudentAdvisor(
        studentUserId: studentUserId,
        advisorUserId: selected.isEmpty ? null : selected,
      );
      await _reload();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(selected.isEmpty
              ? 'Faculty Advisor assignment removed.'
              : 'Faculty Advisor assigned. Pending certificates will appear in their review queue.'),
        ));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Could not update the Faculty Advisor assignment: $error'),
        ));
      }
    }
  }

  Future<void> _importRoster() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['csv', 'xlsx'],
      );
      if (files.isEmpty) return;
      final file = files.first;
      final bytes = await file.readAsBytes();
      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        throw const FormatException('Choose a class list smaller than 5 MB.');
      }
      final extension = file.extension?.toLowerCase();
      final grid = extension == 'csv'
          ? _parseCsv(utf8.decode(bytes, allowMalformed: false))
          : _parseWorkbook(bytes);
      if (grid.length < 2) {
        throw const FormatException('The file needs a header row and at least one person.');
      }
      final headers = grid.first.map(_normalizeHeader).toList();
      final rows = <Map<String, dynamic>>[];
      for (final line in grid.skip(1)) {
        final row = <String, dynamic>{};
        for (var index = 0; index < headers.length && index < line.length; index++) {
          final key = headers[index];
          final value = line[index].trim();
          if (_rosterFields.contains(key) && value.isNotEmpty) row[key] = value;
        }
        if (row.values.any((value) => value.toString().isNotEmpty)) rows.add(row);
      }
      for (final required in const ['email', 'display_name', 'role']) {
        if (!headers.contains(required)) {
          throw FormatException('Missing required column: $required');
        }
      }
      if (rows.isEmpty) throw const FormatException('No class-list entries were found.');
      setState(() => _importingRoster = true);
      final result = await _repository.importRoster(rows);
      if (!mounted) return;
      final imported = result['roster_entries'] ?? rows.length;
      final activated = result['accounts_activated'] ?? 0;
      final awaiting = result['awaiting_signup'] ?? 0;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Imported $imported entries. $activated accounts activated; $awaiting are waiting for sign-up.'),
      ));
      await _reload();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Class list was not imported: $error')));
      }
    } finally {
      if (mounted) setState(() => _importingRoster = false);
    }
  }

  List<List<String>> _parseWorkbook(Uint8List bytes) {
    final workbook = Excel.decodeBytes(bytes);
    if (workbook.tables.isEmpty) throw const FormatException('The workbook has no sheets.');
    final sheet = workbook.tables.values.first;
    return sheet.rows.map((row) => row.map((cell) => cell?.value?.toString() ?? '').toList()).toList();
  }

  List<List<String>> _parseCsv(String input) {
    final text = input.replaceFirst('\uFEFF', '');
    final rows = <List<String>>[];
    var row = <String>[];
    var field = StringBuffer();
    var quoted = false;
    for (var index = 0; index < text.length; index++) {
      final char = text[index];
      if (char == '"') {
        if (quoted && index + 1 < text.length && text[index + 1] == '"') {
          field.write('"');
          index++;
        } else {
          quoted = !quoted;
        }
      } else if (!quoted && char == ',') {
        row.add(field.toString());
        field = StringBuffer();
      } else if (!quoted && (char == '\n' || char == '\r')) {
        if (char == '\r' && index + 1 < text.length && text[index + 1] == '\n') index++;
        row.add(field.toString());
        rows.add(row);
        row = <String>[];
        field = StringBuffer();
      } else {
        field.write(char);
      }
    }
    if (quoted) throw const FormatException('A quoted CSV field was not closed.');
    if (field.length > 0 || row.isNotEmpty) {
      row.add(field.toString());
      rows.add(row);
    }
    return rows.where((line) => line.any((value) => value.trim().isNotEmpty)).toList();
  }

  String _normalizeHeader(String value) {
    final header = value.replaceFirst('\uFEFF', '').trim().toLowerCase()
        .replaceAll(RegExp(r'[\s-]+'), '_');
    return const {
      'name': 'display_name',
      'student_name': 'display_name',
      'department': 'department_code',
      'student_id': 'roll_number',
      'official_student_id': 'roll_number',
      'start_year': 'batch_start_year',
      'end_year': 'batch_end_year',
      'advisor': 'advisor_email',
    }[header] ?? header;
  }

  static const _rosterFields = {
    'email', 'display_name', 'role', 'department_code', 'roll_number',
    'batch_start_year', 'batch_end_year', 'entry_type', 'employee_code',
    'admin_role', 'advisor_email',
  };

  Widget _submissions(Map<String, dynamic> data) {
    final rows = _rows(data);
    return Column(children: [
      Row(children: [
        Text('${data['total_count'] ?? rows.length} submissions', style: const TextStyle(color: AdminColors.muted)),
        const Spacer(),
        DropdownButton<String>(
          value: _status,
          items: const ['All statuses', 'Submitted', 'Flagged', 'Approved', 'Rejected']
              .map((status) => DropdownMenuItem(value: status, child: Text(status))).toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              _status = value;
              _data = _load();
            });
          },
        ),
      ]),
      const SizedBox(height: 8),
      if (rows.isEmpty) const AdminCard(child: Text('No submissions match this view.')),
      for (final row in rows)
        AdminCard(child: ListTile(
          title: Text(row['title'] as String? ?? 'Activity'),
          subtitle: Text('${row['student_name'] ?? 'Student'} · ${row['roll_number'] ?? ''}\n${row['activity_type'] ?? ''} · ${row['activity_group'] ?? ''} · ${row['department'] ?? ''}'),
          isThreeLine: true,
          trailing: StatusPill((row['status'] as String? ?? '').toUpperCase(), color: _statusColor(row['status'] as String?)),
          onTap: () async {
            final status = row['status'] as String? ?? '';
            final canDecide = widget.user.role.canEdit && (status == 'submitted' || status == 'flagged');
            final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(
              builder: (_) => LiveReviewScreen(
                record: _claims.adminReviewRecord(row),
                repository: _claims,
                canDecide: canDecide,
              ),
            ));
            if (changed == true && mounted) await _reload();
          },
        )),
    ]);
  }

  Widget _audit(Map<String, dynamic> data) {
    final rows = _rows(data);
    return Column(children: [
      if (rows.isEmpty) const AdminCard(child: Text('No audit entries are visible in your access scope.')),
      for (final row in rows)
        AdminCard(child: ExpansionTile(
          title: Text('${row['action'] ?? 'Action'} · ${row['target_table'] ?? ''}'),
          subtitle: Text('${row['actor_name'] ?? 'System'} · ${row['created_at'] ?? ''}'),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [Align(alignment: Alignment.centerLeft, child: SelectableText(
            'Reason: ${row['reason'] ?? ''}\nBefore: ${row['old_values'] ?? {}}\nAfter: ${row['new_values'] ?? {}}',
          ))],
        )),
    ]);
  }

  Widget _rulebook(Map<String, dynamic> data) {
    final rows = _rows(data);
    final cycles = ((data['cycles'] as List<dynamic>?) ?? const [])
        .map((value) => Map<String, dynamic>.from(value as Map))
        .toList();
    return Column(children: [
      const AdminCard(child: Text('Rules define the activity type, group, and maximum award. Changes are recorded in the audit log.')),
      if (widget.user.role.canEdit)
        Align(alignment: Alignment.centerRight, child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: FilledButton.icon(
            onPressed: cycles.isEmpty ? null : () => _editRule(cycles: cycles),
            icon: const Icon(Icons.add),
            label: const Text('Add rule'),
          ),
        )),
      if (cycles.isEmpty) const AdminCard(child: Text('Create an academic cycle before adding activity rules.')),
      for (final row in rows)
        AdminCard(child: ListTile(
          title: Text(row['name'] as String? ?? row['code'] as String? ?? 'Rule'),
          subtitle: Text('${row['code'] ?? ''} · ${row['activity_group'] ?? ''} · cycle ${row['academic_cycle_id'] ?? ''} · ${row['is_active'] == true ? 'Active' : 'Inactive'}'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('${row['points'] ?? 0} pts'),
            if (widget.user.role.canEdit) IconButton(
              tooltip: 'Edit activity rule',
              onPressed: () => _editRule(rule: row, cycles: cycles),
              icon: const Icon(Icons.edit_outlined),
            ),
          ]),
        )),
    ]);
  }

  Widget _academicCycles(Map<String, dynamic> data) {
    final rows = _rows(data);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const AdminCard(child: Text('Each student cohort can have its own active academic cycle and rule set. Students are matched by batch start and end year; activity dates must also fall inside the cycle dates.')),
      if (widget.user.role.canEdit)
        Align(alignment: Alignment.centerRight, child: Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 8),
          child: FilledButton.icon(
            onPressed: () => _editCycle(),
            icon: const Icon(Icons.add),
            label: const Text('Add cycle'),
          ),
        )),
      if (rows.isEmpty) const AdminCard(child: Text('No academic cycle is set. Add the approved semester dates before submissions can be accepted.')),
      for (final row in rows)
        AdminCard(child: ListTile(
          title: Text(row['name'] as String? ?? 'Academic cycle'),
          subtitle: Text('Batch ${row['batch_start_year'] ?? '?'}–${row['batch_end_year'] ?? '?'} · ${row['starts_on'] ?? ''} to ${row['ends_on'] ?? ''}\nRegular ${row['regular_total_cap']}/${row['regular_group_cap']} · Lateral ${row['lateral_total_cap']}/${row['lateral_group_cap']}'),
          isThreeLine: true,
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            StatusPill(row['is_active'] == true ? 'ACTIVE' : 'INACTIVE', color: row['is_active'] == true ? AdminColors.greenDark : AdminColors.slate),
            if (widget.user.role.canEdit) IconButton(
              tooltip: 'Edit academic cycle',
              onPressed: () => _editCycle(cycle: row),
              icon: const Icon(Icons.edit_outlined),
            ),
          ]),
        )),
    ]);
  }

  Future<void> _editCycle({Map<String, dynamic>? cycle}) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _CycleEditorDialog(cycle: cycle),
    );
    if (result == null) return;
    try {
      await _repository.saveAcademicCycle(
        id: cycle?['id'] as String?,
        name: result['name'] as String,
        startsOn: result['starts_on'] as DateTime,
        endsOn: result['ends_on'] as DateTime,
        batchStartYear: result['batch_start_year'] as int,
        batchEndYear: result['batch_end_year'] as int,
        active: result['active'] as bool,
        regularTotalCap: result['regular_total_cap'] as int,
        regularGroupCap: result['regular_group_cap'] as int,
        lateralTotalCap: result['lateral_total_cap'] as int,
        lateralGroupCap: result['lateral_group_cap'] as int,
      );
      await _reload();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save cycle: $error')));
    }
  }

  Future<void> _editRule({Map<String, dynamic>? rule, required List<Map<String, dynamic>> cycles}) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _RuleEditorDialog(rule: rule, cycles: cycles),
    );
    if (result == null) return;
    try {
      await _repository.saveActivityRule(
        id: rule?['id'] as String?,
        cycleId: result['cycle_id'] as String,
        code: result['code'] as String,
        name: result['name'] as String,
        group: result['group'] as String,
        points: result['points'] as int,
        active: result['active'] as bool,
      );
      await _reload();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save rule: $error')));
    }
  }

  Widget _portalSync(Map<String, dynamic> data) {
    final rows = _rows(data);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const AdminCard(child: Text('Portal sending is disabled until an approved portal connection is configured. Approved point awards are safely queued and no data is being sent.')),
      const SizedBox(height: 8),
      for (final row in rows)
        AdminCard(child: ListTile(
          title: Text('${row['title'] ?? 'Award'} · ${row['roll_number'] ?? ''}'),
          subtitle: Text('${row['department'] ?? ''} · ${row['activity_group'] ?? ''} · ${row['status'] ?? ''}'),
          trailing: Text('${row['points'] ?? 0} pts'),
        )),
    ]);
  }

  Widget _metric(String title, int value) => SizedBox(
        width: 190,
        child: AdminCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: AdminColors.muted, fontSize: 12)),
          const SizedBox(height: 8),
          Text('$value', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        ])),
      );

  List<Map<String, dynamic>> _rows(Map<String, dynamic> data) =>
      ((data['rows'] ?? data['departments']) as List<dynamic>? ?? const [])
          .map((value) => Map<String, dynamic>.from(value as Map))
          .toList();

  int _sum(List<Map<String, dynamic>> rows, String key) => rows.fold<int>(
        0, (total, row) => total + ((row[key] as num?)?.toInt() ?? 0));

  Color _statusColor(String? status) => switch (status) {
        'flagged' || 'rejected' => AdminColors.red,
        'submitted' || 'processing' || 'needs_resubmission' => AdminColors.amber,
        _ => AdminColors.greenDark,
      };
}

class _CycleEditorDialog extends StatefulWidget {
  const _CycleEditorDialog({this.cycle});
  final Map<String, dynamic>? cycle;

  @override
  State<_CycleEditorDialog> createState() => _CycleEditorDialogState();
}

class _CycleEditorDialogState extends State<_CycleEditorDialog> {
  late final TextEditingController _name;
  late final TextEditingController _starts;
  late final TextEditingController _ends;
  late final TextEditingController _batchStart;
  late final TextEditingController _batchEnd;
  late final TextEditingController _regularTotal;
  late final TextEditingController _regularGroup;
  late final TextEditingController _lateralTotal;
  late final TextEditingController _lateralGroup;
  late bool _active;
  String? _error;

  @override
  void initState() {
    super.initState();
    final cycle = widget.cycle ?? const <String, dynamic>{};
    _name = TextEditingController(text: cycle['name'] as String? ?? '');
    _starts = TextEditingController(text: cycle['starts_on'] as String? ?? '');
    _ends = TextEditingController(text: cycle['ends_on'] as String? ?? '');
    _batchStart = TextEditingController(text: '${cycle['batch_start_year'] ?? _yearFrom(cycle['starts_on'] as String?)}');
    _batchEnd = TextEditingController(text: '${cycle['batch_end_year'] ?? _yearFrom(cycle['ends_on'] as String?)}');
    _regularTotal = TextEditingController(text: '${cycle['regular_total_cap'] ?? 120}');
    _regularGroup = TextEditingController(text: '${cycle['regular_group_cap'] ?? 40}');
    _lateralTotal = TextEditingController(text: '${cycle['lateral_total_cap'] ?? 90}');
    _lateralGroup = TextEditingController(text: '${cycle['lateral_group_cap'] ?? 30}');
    _active = cycle['is_active'] as bool? ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _starts.dispose();
    _ends.dispose();
    _batchStart.dispose();
    _batchEnd.dispose();
    _regularTotal.dispose();
    _regularGroup.dispose();
    _lateralTotal.dispose();
    _lateralGroup.dispose();
    super.dispose();
  }

  void _save() {
    final start = DateTime.tryParse(_starts.text.trim());
    final end = DateTime.tryParse(_ends.text.trim());
    final batchStart = int.tryParse(_batchStart.text.trim());
    final batchEnd = int.tryParse(_batchEnd.text.trim());
    final regularTotal = int.tryParse(_regularTotal.text.trim());
    final regularGroup = int.tryParse(_regularGroup.text.trim());
    final lateralTotal = int.tryParse(_lateralTotal.text.trim());
    final lateralGroup = int.tryParse(_lateralGroup.text.trim());
    if (_name.text.trim().isEmpty || start == null || end == null ||
        batchStart == null || batchEnd == null || batchEnd < batchStart ||
        regularTotal == null || regularGroup == null || lateralTotal == null || lateralGroup == null) {
      setState(() => _error = 'Enter a name, valid dates, a valid cohort year range, and positive point limits.');
      return;
    }
    if (end.isBefore(start) || [regularTotal, regularGroup, lateralTotal, lateralGroup].any((value) => value < 1) ||
        regularTotal > regularGroup * 3 || lateralTotal > lateralGroup * 3) {
      setState(() => _error = 'Check the date order and point limits. Total limits cannot exceed three group limits.');
      return;
    }
    Navigator.of(context).pop({
      'name': _name.text.trim(),
      'starts_on': start,
      'ends_on': end,
      'batch_start_year': batchStart,
      'batch_end_year': batchEnd,
      'active': _active,
      'regular_total_cap': regularTotal,
      'regular_group_cap': regularGroup,
      'lateral_total_cap': lateralTotal,
      'lateral_group_cap': lateralGroup,
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.cycle == null ? 'Add academic cycle' : 'Edit academic cycle'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Cycle name')),
          TextField(controller: _starts, decoration: const InputDecoration(labelText: 'Starts on (YYYY-MM-DD)')),
          TextField(controller: _ends, decoration: const InputDecoration(labelText: 'Ends on (YYYY-MM-DD)')),
          Row(children: [
            Expanded(child: TextField(controller: _batchStart, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Batch start year'))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _batchEnd, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Batch end year'))),
          ]),
          const SizedBox(height: 8),
          const Align(alignment: Alignment.centerLeft, child: Text('Regular student limits')),
          Row(children: [Expanded(child: TextField(controller: _regularTotal, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total cap'))), const SizedBox(width: 8), Expanded(child: TextField(controller: _regularGroup, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Each group')))]),
          const SizedBox(height: 8),
          const Align(alignment: Alignment.centerLeft, child: Text('Lateral entry limits')),
          Row(children: [Expanded(child: TextField(controller: _lateralTotal, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total cap'))), const SizedBox(width: 8), Expanded(child: TextField(controller: _lateralGroup, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Each group')))]),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Activate for this cohort'), value: _active, onChanged: (value) => setState(() => _active = value)),
          if (_error != null) Align(alignment: Alignment.centerLeft, child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          FilledButton(onPressed: _save, child: const Text('Save cycle')),
        ],
      );

  int _yearFrom(String? value) => DateTime.tryParse(value ?? '')?.year ?? DateTime.now().year;
}

class _RuleEditorDialog extends StatefulWidget {
  const _RuleEditorDialog({required this.cycles, this.rule});
  final List<Map<String, dynamic>> cycles;
  final Map<String, dynamic>? rule;

  @override
  State<_RuleEditorDialog> createState() => _RuleEditorDialogState();
}

class _RuleEditorDialogState extends State<_RuleEditorDialog> {
  late final TextEditingController _code;
  late final TextEditingController _name;
  late final TextEditingController _points;
  late String _cycleId;
  late String _group;
  late bool _active;
  String? _error;

  @override
  void initState() {
    super.initState();
    final rule = widget.rule ?? const <String, dynamic>{};
    _code = TextEditingController(text: rule['code'] as String? ?? '');
    _name = TextEditingController(text: rule['name'] as String? ?? '');
    _points = TextEditingController(text: '${rule['points'] ?? 10}');
    _cycleId = rule['academic_cycle_id'] as String? ?? widget.cycles.first['id'] as String;
    _group = rule['activity_group'] as String? ?? 'group_i';
    _active = rule['is_active'] as bool? ?? true;
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _points.dispose();
    super.dispose();
  }

  void _save() {
    final points = int.tryParse(_points.text.trim());
    if (_code.text.trim().isEmpty || _name.text.trim().isEmpty || points == null || points < 1) {
      setState(() => _error = 'Enter a code, rule name, and positive point value.');
      return;
    }
    Navigator.of(context).pop({
      'cycle_id': _cycleId,
      'code': _code.text.trim(),
      'name': _name.text.trim(),
      'group': _group,
      'points': points,
      'active': _active,
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.rule == null ? 'Add activity rule' : 'Edit activity rule'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            initialValue: _cycleId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Academic cycle'),
            items: widget.cycles.map((cycle) => DropdownMenuItem<String>(
              value: cycle['id'] as String,
              child: Text(cycle['name'] as String? ?? 'Cycle'),
            )).toList(),
            onChanged: (value) { if (value != null) setState(() => _cycleId = value); },
          ),
          TextField(controller: _code, decoration: const InputDecoration(labelText: 'Rule code')),
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Rule name')),
          DropdownButtonFormField<String>(
            initialValue: _group,
            decoration: const InputDecoration(labelText: 'Activity group'),
            items: const [
              DropdownMenuItem(value: 'group_i', child: Text('Group I')),
              DropdownMenuItem(value: 'group_ii', child: Text('Group II')),
              DropdownMenuItem(value: 'group_iii', child: Text('Group III')),
            ],
            onChanged: (value) { if (value != null) setState(() => _group = value); },
          ),
          TextField(controller: _points, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Points')),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Rule is active'), value: _active, onChanged: (value) => setState(() => _active = value)),
          if (_error != null) Align(alignment: Alignment.centerLeft, child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          FilledButton(onPressed: _save, child: const Text('Save rule')),
        ],
      );
}
