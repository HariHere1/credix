import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../data/mock_data.dart';
import '../../models/certificate.dart';
import '../../backend/supabase_config.dart';
import '../../modules/claims/supabase_credix_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/slide_confirm_button.dart';
import '../../models/student.dart';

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
  String _selectedType = kActivityTypes.first;
  ActivityGroup _selectedGroup = ActivityGroup.groupI;
  final _titleCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _labelCtrl = TextEditingController();

  bool get _showLabelField => _selectedType == 'Other';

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
        SnackBar(content: Text(error.toString().replaceFirst('FormatException: ', ''))),
      );
    }
  }

  Future<void> _submit() async {
    // Text and separators are stored as UTF-8.
    // springs back so the student can retry.
    if (_selectedFileName == null || _selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please select a file first.')));
      throw StateError('no file selected');
    }
    if (_showLabelField && _labelCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please describe the activity.')));
      throw StateError('missing activity description');
    }
    if (_titleCtrl.text.trim().isEmpty || _dateCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Please enter the activity title and date.')));
      throw StateError('missing title or date');
    }

    final activityType =
        _showLabelField ? _labelCtrl.text.trim() : _selectedType;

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
        throw const FormatException('The selected file has no supported extension.');
      }
      _objectPath ??= repository.newObjectPath(extension);
      try {
        await repository.uploadAndSubmit(
          file: _selectedFile!,
          objectPath: _objectPath!,
          title: _titleCtrl.text,
          activityType: activityType,
          group: _selectedGroup,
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
        const SnackBar(content: Text('Certificate submitted for advisor review.')),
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
      group: _selectedGroup,
      uploadDate: _dateCtrl.text.trim(),
      status: CertificateStatus.pending,
      fileName: _selectedFileName!,
      extractedFields: ExtractedFields(
        detectedType: 'Detecting...',
        issuer: 'Detecting...',
        duration: 'Detecting...',
        grade: 'Detecting...',
        completionDate: 'Detecting...',
      ),
      pointsAwarded: 0,
      pointsIfTrusted: 10,
    );

    kMockCertificates.add(newCert);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Certificate uploaded • status: Pending')));

    // Let the confirmed state land briefly before leaving.
    await Future.delayed(Duration(milliseconds: 700));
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
      appBar: AppBar(title: Text('Upload')),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index != 0) Navigator.of(context).pop();
        },
        destinations: [
          NavigationDestination(
              icon: Icon(Icons.workspace_premium_outlined),
              selectedIcon: Icon(Icons.workspace_premium_rounded),
              label: 'Certificates'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded),
              label: 'Points'),
          NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Account'),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppSpacing.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Add your certificate',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w600)),
            SizedBox(height: 6),
            Text(
                'Select the activity type and upload the certificate for review.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            SizedBox(height: AppSpacing.lg),
            TextFormField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                  labelText: 'Activity title',
                  hintText: 'Enter activity title'),
            ),
            SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _selectedType,
              decoration: InputDecoration(labelText: 'Activity type'),
              dropdownColor: AppColors.surface,
              items: kActivityTypes
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) =>
                  setState(() => _selectedType = v ?? _selectedType),
            ),
            SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<ActivityGroup>(
              initialValue: _selectedGroup,
              decoration: InputDecoration(labelText: 'Activity group'),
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
            if (_showLabelField) ...[
              SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _labelCtrl,
                decoration: InputDecoration(
                    labelText: 'Describe the activity',
                    hintText: 'e.g., Paper presentation at XYZ College'),
              ),
            ],
            SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _dateCtrl,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(
                  labelText: 'Activity date',
                  hintText: 'YYYY-MM-DD',
                  suffixIcon: Icon(Icons.calendar_month_outlined)),
            ),
            SizedBox(height: AppSpacing.lg),
            Text('Certificate',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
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
                      width: _selectedFileName != null ? 1.5 : 1),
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
                    SizedBox(height: 8),
                    Text(
                      _selectedFileName ?? 'Tap to select a file',
                      style: TextStyle(
                          color: _selectedFileName != null
                              ? AppColors.accent
                              : AppColors.textDisabled,
                          fontSize: 13,
                          fontWeight: FontWeight.w500),
                    ),
                    SizedBox(height: 4),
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
                  color: AppColors.textDisabled, fontSize: 12, height: 1.6),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
