import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/certificate.dart';
import '../../modules/claims/supabase_credix_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/slide_confirm_button.dart';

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
  final _ruleSearchController = TextEditingController();
  late Future<List<ActivityRuleRecord>> _rulesFuture;
  String? _selectedRuleId;
  String? _signedUrl;
  bool _working = false;

  Certificate get _certificate => widget.record.certificate;

  @override
  void initState() {
    super.initState();
    _ruleSearchController.text = widget.record.certificate.activityType;
    _rulesFuture = widget.repository.activeRules(cycleId: widget.record.cycleId);
    if (widget.record.objectPath.isNotEmpty) _loadSignedUrl();
    if (widget.record.objectPath.isEmpty) _signedUrl = '';
  }

  Future<void> _loadSignedUrl() async {
    try {
      final url = await widget.repository.signedCertificateUrl(widget.record.objectPath);
      if (mounted) setState(() => _signedUrl = url);
    } catch (_) {
      if (mounted) setState(() => _signedUrl = '');
    }
  }

  Future<String> _freshSignedUrl() =>
      widget.repository.signedCertificateUrl(widget.record.objectPath);

  Future<void> _openCertificate() async {
    try {
      final url = await _freshSignedUrl();
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) _message('Could not open this certificate file.');
    } catch (error) {
      if (mounted) _message('Could not open this certificate file: $error');
    }
  }

  Future<void> _copyCertificateLink() async {
    try {
      final url = await _freshSignedUrl();
      await Clipboard.setData(ClipboardData(text: url));
      if (mounted) _message('Private file link copied. It expires in one minute.');
    } catch (error) {
      if (mounted) _message('Could not create a private file link: $error');
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _pointsController.dispose();
    _ruleSearchController.dispose();
    super.dispose();
  }

  Future<void> _decide(String action, {ActivityRuleRecord? rule}) async {
    if (!widget.canDecide) return;
    if (_reasonController.text.trim().isEmpty) {
      _message('Add a short reason before saving the review.');
      throw StateError('Review reason is required.');
    }
    if (action != 'rejected' && rule == null) {
      _message('Choose an active activity rule first.');
      throw StateError('An active activity rule is required.');
    }
    final points = action == 'rejected'
        ? null
        : (int.tryParse(_pointsController.text.trim()) ?? rule!.points);
    if (points != null && rule != null && (points < 1 || points > rule.points)) {
      _message('Points must be from 1 to ${rule.points}.');
      throw StateError('Points are outside the allowed range.');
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
      if (mounted && error is! StateError) {
        _message('Review could not be saved: $error');
      }
      rethrow;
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
            final query = _ruleSearchController.text.trim().toLowerCase();
            final available = rules.where((rule) => query.isEmpty ||
                rule.name.toLowerCase().contains(query) || rule.code.toLowerCase().contains(query) ||
                _groupLabel(rule.group).toLowerCase().contains(query)).toList();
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
                    Text('Activity date: ${_reviewDate(_certificate.uploadDate)}'),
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
                  Card(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Could not load active rules.'),
                          SizedBox(height: AppSpacing.xs),
                          Text(
                            snapshot.error.toString(),
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => setState(() {
                                _rulesFuture = widget.repository.activeRules(
                                  cycleId: widget.record.cycleId,
                                );
                              }),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Try again'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (rules.isEmpty)
                  Card(
                    color: AppColors.surfaceVariant,
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.rule_folder_outlined, color: AppColors.accentDark),
                          SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'No active rules for this academic cycle',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: AppSpacing.xs),
                                Text(
                                  'Ask an admin to add the approved activity rules. Approval will be available after a rule is configured.',
                                  style: TextStyle(color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  TextField(
                    controller: _ruleSearchController,
                    enabled: !_working,
                    decoration: const InputDecoration(
                      labelText: 'Find the matching rule',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                    onChanged: (_) => setState(() {
                      _selectedRuleId = null;
                      _pointsController.clear();
                    }),
                  ),
                  const SizedBox(height: 8),
                  if (available.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('No rules match this activity. Try a shorter search or ask an admin to add the rule.'),
                    )
                  else
                  DropdownButtonFormField<String>(
                    initialValue: available.any((rule) => rule.id == selected?.id) ? selected?.id : null,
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
                  SlideConfirmButton(
                    label: selected == null
                        ? 'Choose a rule to approve'
                        : selected.group == _certificate.group &&
                                (int.tryParse(_pointsController.text) ?? selected.points) == selected.points
                            ? 'Slide to approve +${selected.points} pts'
                            : 'Slide to correct & approve',
                    loadingLabel: 'Saving approval...',
                    confirmedLabel: 'Approved',
                    errorLabel: 'Could not save approval',
                    onConfirm: () => _decide('approved', rule: selected),
                  ),
                  const SizedBox(height: 8),
                  SlideConfirmButton(
                    label: 'Slide to reject',
                    loadingLabel: 'Saving rejection...',
                    confirmedLabel: 'Rejected',
                    errorLabel: 'Could not save rejection',
                    fillColor: AppColors.error,
                    thumbColor: AppColors.error,
                    onConfirm: () => _decide('rejected'),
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
    return Card(
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.cardPadding,
          vertical: AppSpacing.xs,
        ),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.accentSoft,
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          ),
          child: Icon(Icons.picture_as_pdf_outlined, color: AppColors.accentDark),
        ),
        title: Text(
          _certificate.fileName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: const Text('Private PDF certificate'),
        trailing: IconButton(
          tooltip: 'Copy private file link',
          icon: const Icon(Icons.content_copy_rounded),
          onPressed: _copyCertificateLink,
        ),
        onTap: _openCertificate,
      ),
    );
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

String _reviewDate(String value) {
  final date = DateTime.tryParse(value);
  if (date == null) return value;
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final local = date.toLocal();
  return '${local.day} ${months[local.month - 1]} ${local.year}';
}
