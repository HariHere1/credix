import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../backend/supabase_config.dart';
import '../../data/mock_data.dart';
import '../../models/certificate.dart';
import '../../models/student.dart';
import '../../modules/claims/supabase_credix_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/slide_confirm_button.dart';

class UploadScreen extends StatefulWidget {
  final Student student;
  const UploadScreen({super.key, required this.student});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  String? _selectedFileName;
  PlatformFile? _selectedFile;
  String? _objectPath;
  _ActivityOption? _selectedActivity;
  ActivityGroup _selectedGroup = ActivityGroup.groupI;
  List<ActivityRuleRecord> _rules = const [];
  Object? _rulesError;
  bool _loadingRules = false;
  final _titleCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _labelCtrl = TextEditingController();

  bool get _showLabelField =>
      _selectedActivity?.name == 'Other' && _selectedActivity?.rule == null;

  List<_ActivityOption> get _activities => SupabaseConfig.isConfigured
      ? _rules.map(_ActivityOption.fromRule).toList()
      : kActivityTypes.map((name) => _ActivityOption.demo(name)).toList();

  ActivityGroup get _submissionGroup =>
      _selectedActivity?.group ?? _selectedGroup;

  @override
  void initState() {
    super.initState();
    if (SupabaseConfig.isConfigured) _loadRules();
    if (!SupabaseConfig.isConfigured) {
      _selectedActivity = _ActivityOption.demo(kActivityTypes.first);
    }
  }

  Future<void> _loadRules() async {
    setState(() {
      _loadingRules = true;
      _rulesError = null;
    });
    try {
      final rules = await SupabaseCredixRepository().activeRules();
      if (!mounted) return;
      setState(() {
        _rules = rules;
        _rulesError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _rulesError = error);
    } finally {
      if (mounted) setState(() => _loadingRules = false);
    }
  }

  Future<void> _chooseActivity() async {
    final activities = _activities;
    if (activities.isEmpty || _loadingRules || _rulesError != null) return;
    final choice = await showModalBottomSheet<_ActivityOption>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _ActivityPickerSheet(
        activities: activities,
        selectedId: _selectedActivity?.id,
      ),
    );
    if (choice == null || !mounted) return;
    setState(() {
      _selectedActivity = choice;
      if (choice.group != null) _selectedGroup = choice.group!;
      _labelCtrl.clear();
    });
  }

  Future<void> _pickFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (files.isEmpty) return;
      final file = files.first;
      final size = await file.length();
      if (size != null && size > 15728640) {
        throw const FormatException('The file is larger than the 15 MB limit.');
      }
      setState(() {
        _selectedFile = file;
        _selectedFileName = file.name;
        _objectPath = null;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text(error.toString().replaceFirst('FormatException: ', ''))),
      );
    }
  }

  Future<void> _submit() async {
    if (_selectedActivity == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose an activity from the rulebook.')),
      );
      throw StateError('missing activity rule');
    }
    if (_selectedFileName == null || _selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a file first.')),
      );
      throw StateError('no file selected');
    }
    if (_showLabelField && _labelCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please describe the activity.')),
      );
      throw StateError('missing activity description');
    }
    if (_titleCtrl.text.trim().isEmpty || _dateCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please enter the activity title and date.'),
      ));
      throw StateError('missing title or date');
    }

    final activityType =
        _showLabelField ? _labelCtrl.text.trim() : _selectedActivity!.name;
    final activityDate = DateTime.tryParse(_dateCtrl.text.trim());
    if (activityDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter the activity date as YYYY-MM-DD.')),
      );
      throw const FormatException('invalid activity date');
    }

    if (SupabaseConfig.isConfigured) {
      final repository = SupabaseCredixRepository();
      final extension = _selectedFile!.extension?.toLowerCase();
      if (extension == null) {
        throw const FormatException(
            'The selected file has no supported extension.');
      }
      _objectPath ??= repository.newObjectPath(extension);
      try {
        await repository.uploadAndSubmit(
          file: _selectedFile!,
          objectPath: _objectPath!,
          title: _titleCtrl.text,
          activityType: activityType,
          group: _submissionGroup,
          activityDate: activityDate,
        );
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Upload failed. You can retry: $error')),
          );
        }
        rethrow;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Certificate submitted for advisor review.')),
      );
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (mounted) Navigator.of(context).pop(true);
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 500));
    final newCert = Certificate(
      id: 'c${DateTime.now().millisecondsSinceEpoch}',
      studentId: widget.student.id,
      title: _titleCtrl.text.trim(),
      activityType: activityType,
      group: _submissionGroup,
      uploadDate: _dateCtrl.text.trim(),
      status: CertificateStatus.pending,
      fileName: _selectedFileName!,
      extractedFields: const ExtractedFields(
        detectedType: 'Detecting...',
        issuer: 'Detecting...',
        duration: 'Detecting...',
        grade: 'Detecting...',
        completionDate: 'Detecting...',
      ),
      pointsAwarded: 0,
      pointsIfTrusted: _selectedActivity?.rule?.points ?? 10,
    );
    kMockCertificates.add(newCert);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Certificate uploaded · status: Pending')),
    );
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _dateCtrl.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload')),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index != 0) Navigator.of(context).pop();
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.workspace_premium_outlined),
            selectedIcon: Icon(Icons.workspace_premium_rounded),
            label: 'Certificates',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Points',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Account',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppSpacing.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Add your certificate',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Choose the activity it belongs to, then add its details.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            SizedBox(height: AppSpacing.lg),
            _activitySelector(),
            if (!SupabaseConfig.isConfigured &&
                _selectedActivity?.group == null) ...[
              SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<ActivityGroup>(
                initialValue: _selectedGroup,
                decoration: const InputDecoration(labelText: 'Activity group'),
                items: ActivityGroup.values
                    .map((group) => DropdownMenuItem(
                          value: group,
                          child: Text(activityGroupLabel(group)),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _selectedGroup = value);
                },
              ),
            ],
            if (_showLabelField) ...[
              SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _labelCtrl,
                decoration: const InputDecoration(
                  labelText: 'Describe the activity',
                  hintText: 'e.g., Paper presentation at XYZ College',
                ),
              ),
            ],
            SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Activity title',
                hintText: 'Enter the event or course name',
              ),
            ),
            SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _dateCtrl,
              keyboardType: TextInputType.datetime,
              decoration: const InputDecoration(
                labelText: 'Activity date',
                hintText: 'YYYY-MM-DD',
                suffixIcon: Icon(Icons.calendar_month_outlined),
              ),
            ),
            SizedBox(height: AppSpacing.lg),
            Text(
              'Certificate',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            SizedBox(height: AppSpacing.sm),
            GestureDetector(
              onTap: _pickFile,
              child: Container(
                height: 140,
                decoration: BoxDecoration(
                  color: _selectedFileName != null
                      ? AppColors.accentContainer
                      : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  border: Border.all(
                    color: _selectedFileName != null
                        ? AppColors.accent
                        : AppColors.border,
                    width: _selectedFileName != null ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _selectedFileName != null
                          ? Icons.insert_drive_file_rounded
                          : Icons.upload_file_rounded,
                      size: 36,
                      color: _selectedFileName != null
                          ? AppColors.accent
                          : AppColors.textDisabled,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _selectedFileName ?? 'Tap to select a file',
                      style: TextStyle(
                        color: _selectedFileName != null
                            ? AppColors.accent
                            : AppColors.textDisabled,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _selectedFileName != null
                          ? 'Tap to change'
                          : 'PDF, JPG, or PNG',
                      style: TextStyle(
                          color: AppColors.textDisabled, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: AppSpacing.xl),
            SlideConfirmButton(
              label: 'Slide to Upload',
              loadingLabel: 'Uploading...',
              confirmedLabel: 'Uploaded',
              onConfirm: _submit,
            ),
            SizedBox(height: AppSpacing.md),
            Text(
              'Your certificate will be stored privately and sent to an advisor for review. Points are added only after approval.',
              style: TextStyle(
                color: AppColors.textDisabled,
                fontSize: 12,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _activitySelector() {
    if (_loadingRules) {
      return InputDecorator(
        decoration: const InputDecoration(labelText: 'Activity from rulebook'),
        child: Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.accent,
              ),
            ),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Loading approved activities',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
            ),
          ],
        ),
      );
    }

    if (_rulesError != null) {
      return Container(
        padding: EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(Icons.wifi_off_rounded, color: AppColors.textSecondary),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Could not load the rulebook activities.',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 13),
              ),
            ),
            TextButton(onPressed: _loadRules, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (SupabaseConfig.isConfigured && _rules.isEmpty) {
      return Container(
        padding: EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.menu_book_outlined, color: AppColors.accentDark),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No activities are available yet',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: AppSpacing.xs),
                  Text(
                    'Ask your faculty advisor to check the active rulebook.',
                    style:
                        TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Reload activities',
              onPressed: _loadRules,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
      );
    }

    final selected = _selectedActivity;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: selected == null
              ? 'Search activities in the rulebook'
              : 'Selected activity: ${selected.name}. Change activity',
          child: Material(
            color: selected == null
                ? AppColors.surfaceVariant
                : AppColors.accentContainer,
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
            child: InkWell(
              onTap: _chooseActivity,
              borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
              child: Container(
                constraints: const BoxConstraints(minHeight: 64),
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                  border: Border.all(
                    color:
                        selected == null ? AppColors.border : AppColors.accent,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      selected == null
                          ? Icons.search_rounded
                          : Icons.menu_book_rounded,
                      color: AppColors.accentDark,
                    ),
                    SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: selected == null
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Activity from rulebook',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Search and choose an activity',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  selected.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  selected.rule == null
                                      ? 'Tap to change activity'
                                      : '${activityGroupLabel(selected.rule!.group)} · ${selected.rule!.points} points in the rulebook',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                    ),
                    SizedBox(width: AppSpacing.sm),
                    Icon(Icons.expand_more_rounded,
                        color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (selected?.rule != null) ...[
          SizedBox(height: AppSpacing.xs),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Text(
              'Final credit is confirmed during advisor review.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ),
        ],
      ],
    );
  }
}

class _ActivityOption {
  const _ActivityOption({
    required this.id,
    required this.name,
    this.rule,
  });

  factory _ActivityOption.fromRule(ActivityRuleRecord rule) =>
      _ActivityOption(id: rule.id, name: rule.name, rule: rule);

  factory _ActivityOption.demo(String name) =>
      _ActivityOption(id: 'demo:$name', name: name);

  final String id;
  final String name;
  final ActivityRuleRecord? rule;

  ActivityGroup? get group => rule?.group;
}

class _ActivityPickerSheet extends StatefulWidget {
  const _ActivityPickerSheet({
    required this.activities,
    required this.selectedId,
  });

  final List<_ActivityOption> activities;
  final String? selectedId;

  @override
  State<_ActivityPickerSheet> createState() => _ActivityPickerSheetState();
}

class _ActivityPickerSheetState extends State<_ActivityPickerSheet> {
  final _searchController = TextEditingController();
  ActivityGroup? _groupFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_ActivityOption> get _filteredActivities {
    final query = _searchController.text.trim().toLowerCase();
    return widget.activities.where((activity) {
      final inGroup = _groupFilter == null || activity.group == _groupFilter;
      final inSearch = query.isEmpty ||
          activity.name.toLowerCase().contains(query) ||
          (activity.rule?.code.toLowerCase().contains(query) ?? false) ||
          (activity.group != null &&
              activityGroupLabel(activity.group!)
                  .toLowerCase()
                  .contains(query));
      return inGroup && inSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final activities = _filteredActivities;
    final hasGroups =
        widget.activities.any((activity) => activity.group != null);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = screenHeight - keyboardHeight;
    final sheetHeight = availableHeight * 0.86;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: SizedBox(
        height: sheetHeight,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.pagePadding,
            AppSpacing.xs,
            AppSpacing.pagePadding,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Choose an activity',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: AppSpacing.xs),
              Text(
                'Search by activity name or browse by group.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              SizedBox(height: AppSpacing.md),
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search ${widget.activities.length} activities',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
              if (hasGroups) ...[
                SizedBox(height: AppSpacing.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _groupChip(null, 'All activities'),
                      for (final group in ActivityGroup.values) ...[
                        SizedBox(width: AppSpacing.xs),
                        _groupChip(group, activityGroupLabel(group)),
                      ],
                    ],
                  ),
                ),
              ],
              SizedBox(height: AppSpacing.md),
              Expanded(
                child: activities.isEmpty
                    ? _emptyResults()
                    : ListView.separated(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        itemCount: activities.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: AppColors.divider,
                        ),
                        itemBuilder: (context, index) {
                          final activity = activities[index];
                          final selected = activity.id == widget.selectedId;
                          return _activityRow(activity, selected);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _groupChip(ActivityGroup? group, String label) {
    final selected = _groupFilter == group;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _groupFilter = group),
      labelStyle: TextStyle(
        color: selected ? AppColors.onAccent : AppColors.textSecondary,
        fontSize: 12,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
      backgroundColor: AppColors.surfaceVariant,
      selectedColor: AppColors.accent,
      side: BorderSide(
        color: selected ? AppColors.accent : AppColors.border,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _activityRow(_ActivityOption activity, bool selected) {
    final group = activity.group;
    final groupColor = group == null ? AppColors.accent : _groupColor(group);
    return Semantics(
      button: true,
      selected: selected,
      label: group == null
          ? activity.name
          : '${activity.name}, ${activityGroupLabel(group)}, ${activity.rule!.points} points',
      child: InkWell(
        onTap: () => Navigator.of(context).pop(activity),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          constraints: const BoxConstraints(minHeight: 68),
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.accentContainer : Colors.transparent,
            border: Border(
              left: BorderSide(
                color: selected ? AppColors.accent : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: groupColor,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.name,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (group != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        activityGroupLabel(group),
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (activity.rule != null) ...[
                SizedBox(width: AppSpacing.sm),
                Text(
                  '${activity.rule!.points}',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(width: AppSpacing.xs),
                Text(
                  'points',
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 11),
                ),
              ],
              if (selected) ...[
                SizedBox(width: AppSpacing.sm),
                Icon(Icons.check_circle_rounded, color: AppColors.accentDark),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyResults() => Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.manage_search_rounded,
                  size: 34, color: AppColors.textSecondary),
              SizedBox(height: AppSpacing.sm),
              Text(
                'No matching activities',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: AppSpacing.xs),
              Text(
                'Try another search or choose a different group.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
      );
}

Color _groupColor(ActivityGroup group) => switch (group) {
      ActivityGroup.groupI => AppColors.groupI,
      ActivityGroup.groupII => AppColors.groupII,
      ActivityGroup.groupIII => AppColors.groupIII,
    };
