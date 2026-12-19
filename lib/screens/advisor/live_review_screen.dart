import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/certificate.dart';
import '../../modules/claims/supabase_credix_repository.dart';
import '../../theme/app_spacing.dart';

class LiveReviewScreen extends StatefulWidget {
  const LiveReviewScreen({
    required this.record,
    required this.repository,
    this.canDecide = true,
    super.key,
  });

  final ReviewQueueRecord record;
  final SupabaseCredixRepository repository;
  final bool canDecide;

  @override
  State<LiveReviewScreen> createState() => _LiveReviewScreenState();
}

class _LiveReviewScreenState extends State<LiveReviewScreen> {
  final _reasonController = TextEditingController();
  final _pointsController = TextEditingController();
  late Future<List<ActivityRuleRecord>> _rulesFuture;
  String? _selectedRuleId;
  String? _signedUrl;
  bool _working = false;

  Certificate get _certificate => widget.record.certificate;

  @override
  void initState() {
    super.initState();
    _rulesFuture = widget.repository.activeRules(cycleId: widget.record.cycleId);
    if (widget.record.objectPath.isNotEmpty) _loadSignedUrl();
  }

  Future<void> _loadSignedUrl() async {
    try {
      final url = await widget.repository.signedCertificateUrl(widget.record.objectPath);
      if (mounted) setState(() => _signedUrl = url);
    } catch (_) {
      if (mounted) setState(() => _signedUrl = '');
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _pointsController.dispose();
    super.dispose();
  }

  Future<void> _decide(String action, {ActivityRuleRecord? rule}) async {
    if (!widget.canDecide) return;
    if (_reasonController.text.trim().isEmpty) {
      _message('Add a short reason before saving the review.');
      return;
    }
    if (action != 'rejected' && rule == null) {
      _message('Choose an active activity rule first.');
      return;
    }
    final points = action == 'rejected'
        ? null
        : (int.tryParse(_pointsController.text.trim()) ?? rule!.points);
    if (points != null && rule != null && (points < 1 || points > rule.points)) {
      _message('Points must be from 1 to ${rule.points}.');
      return;
    }

    setState(() => _working = true);
    try {
      var submittedAction = action;
      if (action == 'approved' &&
          (rule!.group != _certificate.group || points != rule.points)) {
        submittedAction = 'corrected';
      }
      await widget.repository.reviewCertificate(
        certificateId: _certificate.id,
        action: submittedAction,
        reason: _reasonController.text,
        activityRuleId: rule?.id,
        points: submittedAction == 'approved' ? null : points,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) _message('Review could not be saved: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Review certificate')),
        body: FutureBuilder<List<ActivityRuleRecord>>(
          future: _rulesFuture,
          builder: (context, snapshot) {
            final rules = snapshot.data ?? const <ActivityRuleRecord>[];
            final selected = _findRule(rules, _selectedRuleId);
            final compatible = rules.where((rule) => rule.group == _certificate.group).toList();
            final available = _selectedRuleId == null ? compatible : rules;
            return ListView(
              padding: EdgeInsets.all(AppSpacing.pagePadding),
              children: [
                Card(child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.record.studentName, style: Theme.of(context).textTheme.titleMedium),
                    Text('${widget.record.rollNumber}  ·  ${widget.record.batch}'),
                    const Divider(height: 24),
                    Text(_certificate.title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text('${_certificate.activityType}  ·  ${_groupLabel(_certificate.group)}'),
                    Text('Activity date: ${_certificate.uploadDate}'),
                    if ((_certificate.flagReason ?? '').isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text('Needs attention: ${_certificate.flagReason}',
                        style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ],
                  ]),
                )),
                const SizedBox(height: 16),
                Text('Certificate file', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                _filePreview(),
                const SizedBox(height: 16),
                Text('Activity rule', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (!widget.canDecide)
                  const Text('Read-only review access.')
                else if (snapshot.connectionState == ConnectionState.waiting)
                  const Center(child: CircularProgressIndicator())
                else if (snapshot.hasError)
                  Text('Could not load active rules: ${snapshot.error}')
                else if (rules.isEmpty)
                  const Text('No active rules are configured for this academic cycle. Ask an admin to add the approved rules.')
                else ...[
                  DropdownButtonFormField<String>(
                    initialValue: selected?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Rule and point value'),
                    items: available.map((rule) => DropdownMenuItem(
                      value: rule.id,
                      child: Text('${rule.name} · ${_groupLabel(rule.group)} · ${rule.points} pts', overflow: TextOverflow.ellipsis),
                    )).toList(),
                    onChanged: _working ? null : (value) {
                      setState(() {
                        _selectedRuleId = value;
                        final rule = _findRule(rules, value);
                        _pointsController.text = rule?.points.toString() ?? '';
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _pointsController,
                    enabled: !_working && selected != null,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: 'Awarded points', helperText: selected == null ? null : 'Maximum for this rule: ${selected.points}'),
                  ),
                ],
                if (widget.canDecide) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _reasonController,
                  enabled: !_working,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Review reason (required)', alignLabelWithHint: true),
                ),
                const SizedBox(height: 20),
                if (_working) const Center(child: CircularProgressIndicator()) else ...[
                  if (_certificate.status == CertificateStatus.pending || _certificate.status == CertificateStatus.flagged) ...[
                  FilledButton.icon(
                    onPressed: selected == null ? null : () => _decide('approved', rule: selected),
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(selected?.group == _certificate.group ? 'Approve' : 'Correct and approve'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _decide('rejected'),
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Reject'),
                  ),
                  ] else
                    const Text('This certificate has already been reviewed.'),
                ],
                ],
              ],
            );
          },
        ),
      );

  Widget _filePreview() {
    if (_signedUrl == null) return const LinearProgressIndicator();
    if (_signedUrl!.isEmpty) return Text('The private file is unavailable: ${_certificate.fileName}');
    final extension = _certificate.fileName.split('.').last.toLowerCase();
    if (extension == 'jpg' || extension == 'jpeg' || extension == 'png') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(_signedUrl!, height: 220, fit: BoxFit.contain,
          errorBuilder: (context, error, stack) => const Text('Could not display this image.'),
        ),
      );
    }
    return Card(child: ListTile(
      leading: const Icon(Icons.picture_as_pdf_outlined),
      title: Text(_certificate.fileName),
      subtitle: const Text('Copy the short lived link to open this PDF.'),
      trailing: IconButton(
        tooltip: 'Copy file link',
        icon: const Icon(Icons.copy),
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: _signedUrl!));
          if (mounted) _message('Private file link copied. It expires in one minute.');
        },
      ),
    ));
  }
}

ActivityRuleRecord? _findRule(List<ActivityRuleRecord> rules, String? id) {
  for (final rule in rules) {
    if (rule.id == id) return rule;
  }
  return null;
}

String _groupLabel(ActivityGroup group) => switch (group) {
      ActivityGroup.groupI => 'Group I',
      ActivityGroup.groupII => 'Group II',
      ActivityGroup.groupIII => 'Group III',
    };
