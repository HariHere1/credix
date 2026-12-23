import 'package:flutter/material.dart';

import '../admin_theme.dart';
import '../data/pending_account_repository.dart';
import '../models/admin_user.dart';
import '../widgets/admin_card.dart';

class PendingApprovalsScreen extends StatefulWidget {
  const PendingApprovalsScreen({
    required this.actor,
    required this.repository,
    super.key,
  });

  final AdminUser actor;
  final PendingAccountRepository repository;

  @override
  State<PendingApprovalsScreen> createState() => _PendingApprovalsScreenState();
}

class _PendingApprovalsScreenState extends State<PendingApprovalsScreen> {
  List<PendingAccount> _accounts = const [];
  List<DepartmentOption> _departments = const [];
  bool _loading = true;
  String? _error;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.actor.isDemo) {
      setState(() {
        _loading = false;
        _accounts = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.repository.loadPendingAccounts(),
        widget.repository.loadDepartments(widget.actor),
      ]);
      if (!mounted) return;
      setState(() {
        _accounts = results[0] as List<PendingAccount>;
        _departments = results[1] as List<DepartmentOption>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _approve(PendingAccount account) async {
    final details = await showDialog<_ApprovalDetails>(
      context: context,
      builder: (_) => _ApprovalDialog(
        account: account,
        departments: _departments,
      ),
    );
    if (details == null) return;
    setState(() => _busy.add(account.userId));
    try {
      if (details.role == _ApprovalRole.student) {
        await widget.repository.approveStudent(
          account: account,
          displayName: details.displayName,
          departmentCode: details.departmentCode,
          rollNumber: details.rollNumber!,
          batchStartYear: details.batchStartYear!,
          batchEndYear: details.batchEndYear!,
          entryType: details.entryType!,
        );
      } else {
        await widget.repository.approveAdvisor(
          account: account,
          displayName: details.displayName,
          departmentCode: details.departmentCode,
          employeeCode: details.employeeCode,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${account.email} approved as ${details.role.confirmationLabel}.',
          ),
        ),
      );
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busy.remove(account.userId));
    }
  }

  Future<void> _reject(PendingAccount account) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RejectDialog(),
    );
    if (reason == null) return;
    setState(() => _busy.add(account.userId));
    try {
      await widget.repository.reject(account, reason);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${account.email} registration was declined.')),
      );
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busy.remove(account.userId));
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pending approvals',
                        style: TextStyle(
                            fontSize: 27, fontWeight: FontWeight.w700)),
                    SizedBox(height: 5),
                    Text(
                        'Review new account registrations before granting access.',
                        style:
                            TextStyle(color: AdminColors.muted, fontSize: 13)),
                  ]),
            ),
            IconButton(
              tooltip: 'Refresh requests',
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ]),
          const SizedBox(height: 20),
          if (widget.actor.isDemo)
            const _Notice(
              icon: Icons.cloud_off_outlined,
              text:
                  'Demo mode is active. Connect this admin panel to Supabase to view real registrations.',
            )
          else if (_loading)
            const Center(
                child: Padding(
                    padding: EdgeInsets.all(48),
                    child: CircularProgressIndicator()))
          else if (_error != null)
            AdminCard(
              child: Column(children: [
                const Icon(Icons.error_outline,
                    color: AdminColors.red, size: 32),
                const SizedBox(height: 8),
                Text(_error!, textAlign: TextAlign.center),
                TextButton(onPressed: _load, child: const Text('Try again')),
              ]),
            )
          else if (_accounts.isEmpty)
            const _Notice(
              icon: Icons.inbox_outlined,
              text: 'There are no pending registrations right now.',
            )
          else
            ..._accounts.map(_accountCard),
        ]),
      );

  Widget _accountCard(PendingAccount account) {
    final busy = _busy.contains(account.userId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AdminCard(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const CircleAvatar(
            backgroundColor: Color(0xFFE4F2E9),
            child: Icon(Icons.person_outline, color: AdminColors.greenDark),
          ),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(account.displayName,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 3),
              Text(account.email,
                  style:
                      const TextStyle(color: AdminColors.muted, fontSize: 13)),
              const SizedBox(height: 6),
              Text('Registered ${_dateLabel(account.requestedAt)}',
                  style:
                      const TextStyle(color: AdminColors.muted, fontSize: 11)),
            ]),
          ),
          const SizedBox(width: 12),
          OutlinedButton(
            onPressed: busy ? null : () => _reject(account),
            child: const Text('Decline'),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: busy ? null : () => _approve(account),
            icon: busy
                ? const SizedBox.square(
                    dimension: 15,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_rounded, size: 18),
            label: const Text('Approve as…'),
          ),
        ]),
      ),
    );
  }

  String _dateLabel(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
}

class _ApprovalDetails {
  const _ApprovalDetails({
    required this.role,
    required this.displayName,
    required this.departmentCode,
    this.rollNumber,
    this.batchStartYear,
    this.batchEndYear,
    this.entryType,
    this.employeeCode,
  });

  final _ApprovalRole role;
  final String departmentCode;
  final String displayName;
  final String? rollNumber;
  final int? batchStartYear;
  final int? batchEndYear;
  final String? entryType;
  final String? employeeCode;
}

enum _ApprovalRole {
  student('Student', 'a student'),
  facultyAdvisor('Faculty Advisor (FA)', 'a faculty advisor');

  const _ApprovalRole(this.label, this.confirmationLabel);

  final String label;
  final String confirmationLabel;
}

class _ApprovalDialog extends StatefulWidget {
  const _ApprovalDialog({required this.account, required this.departments});
  final PendingAccount account;
  final List<DepartmentOption> departments;

  @override
  State<_ApprovalDialog> createState() => _ApprovalDialogState();
}

class _ApprovalDialogState extends State<_ApprovalDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _displayName =
      TextEditingController(text: widget.account.displayName);
  final _rollNumber = TextEditingController();
  final _startYear = TextEditingController();
  final _endYear = TextEditingController();
  final _employeeCode = TextEditingController();
  String? _departmentCode;
  String _entryType = 'regular';
  _ApprovalRole _role = _ApprovalRole.student;

  @override
  void initState() {
    super.initState();
    if (widget.departments.length == 1) {
      _departmentCode = widget.departments.single.code;
    }
  }

  @override
  void dispose() {
    _displayName.dispose();
    _rollNumber.dispose();
    _startYear.dispose();
    _endYear.dispose();
    _employeeCode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Approve account'),
        content: SizedBox(
          width: 440,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text(
                    'Verify the account role and details before activation.'),
                const SizedBox(height: 16),
                DropdownButtonFormField<_ApprovalRole>(
                  initialValue: _role,
                  decoration: const InputDecoration(labelText: 'Account type'),
                  items: _ApprovalRole.values
                      .map((role) => DropdownMenuItem(
                            value: role,
                            child: Text(role.label),
                          ))
                      .toList(),
                  onChanged: (role) {
                    if (role != null) setState(() => _role = role);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _displayName,
                  decoration: const InputDecoration(labelText: 'Official name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter the official name.'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _departmentCode,
                  decoration:
                      const InputDecoration(labelText: 'Class / department'),
                  items: widget.departments
                      .map((d) => DropdownMenuItem(
                            value: d.code,
                            child: Text(d.name),
                          ))
                      .toList(),
                  onChanged: (value) => setState(() => _departmentCode = value),
                  validator: (value) =>
                      value == null ? 'Select a class.' : null,
                ),
                const SizedBox(height: 12),
                if (_role == _ApprovalRole.student) ...[
                  TextFormField(
                    controller: _rollNumber,
                    decoration: const InputDecoration(
                        labelText: 'Student ID / roll number'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter the official student ID.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: TextFormField(
                        controller: _startYear,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Batch start year'),
                        validator: _validateStartYear,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _endYear,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Batch end year'),
                        validator: _validateYear,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _entryType,
                    decoration: const InputDecoration(labelText: 'Entry type'),
                    items: const [
                      DropdownMenuItem(
                          value: 'regular', child: Text('Regular')),
                      DropdownMenuItem(
                          value: 'lateral', child: Text('Lateral entry')),
                    ],
                    onChanged: (value) =>
                        setState(() => _entryType = value ?? 'regular'),
                  ),
                ] else
                  TextFormField(
                    controller: _employeeCode,
                    decoration: const InputDecoration(
                      labelText: 'Faculty / employee code (optional)',
                    ),
                  ),
              ]),
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (_formKey.currentState?.validate() != true) return;
              int? start;
              int? end;
              if (_role == _ApprovalRole.student) {
                start = int.parse(_startYear.text.trim());
                end = int.parse(_endYear.text.trim());
                if (end < start) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content:
                            Text('Batch end year must follow start year.')),
                  );
                  return;
                }
              }
              Navigator.pop(
                context,
                _ApprovalDetails(
                  role: _role,
                  displayName: _displayName.text.trim(),
                  departmentCode: _departmentCode!,
                  rollNumber: _role == _ApprovalRole.student
                      ? _rollNumber.text.trim()
                      : null,
                  batchStartYear: _role == _ApprovalRole.student ? start : null,
                  batchEndYear: _role == _ApprovalRole.student ? end : null,
                  entryType: _role == _ApprovalRole.student ? _entryType : null,
                  employeeCode: _role == _ApprovalRole.facultyAdvisor
                      ? _employeeCode.text.trim()
                      : null,
                ),
              );
            },
            child: const Text('Approve and activate'),
          ),
        ],
      );

  String? _validateYear(String? value) {
    final year = int.tryParse(value?.trim() ?? '');
    if (year == null || year < 2000 || year > 2205)
      return 'Enter a valid year.';
    return null;
  }

  String? _validateStartYear(String? value) {
    final year = int.tryParse(value?.trim() ?? '');
    if (year == null || year < 2000 || year > 2200) {
      return 'Enter a valid start year.';
    }
    return null;
  }
}

class _RejectDialog extends StatefulWidget {
  const _RejectDialog();

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final _reason = TextEditingController();
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Decline registration'),
        content: TextField(
          controller: _reason,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
              labelText: 'Reason', hintText: 'Add a short explanation'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (_reason.text.trim().isEmpty) return;
              Navigator.pop(context, _reason.text.trim());
            },
            child: const Text('Decline account'),
          ),
        ],
      );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => AdminCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 34, color: AdminColors.muted),
            const SizedBox(height: 10),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AdminColors.muted)),
          ]),
        ),
      );
}
