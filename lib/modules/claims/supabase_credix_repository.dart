import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../backend/supabase_config.dart';
import '../../models/certificate.dart';

class ActivityRuleRecord {
  const ActivityRuleRecord({
    required this.id,
    required this.code,
    required this.name,
    required this.group,
    required this.points,
  });

  final String id;
  final String code;
  final String name;
  final ActivityGroup group;
  final int points;
}

class ReviewQueueRecord {
  const ReviewQueueRecord({
    required this.certificate,
    required this.studentName,
    required this.rollNumber,
    required this.batch,
    required this.objectPath,
    required this.cycleId,
  });

  final Certificate certificate;
  final String studentName;
  final String rollNumber;
  final String batch;
  final String objectPath;
  final String cycleId;
}

/// Supabase adapter for certificate claims, reviews, points, and roster reads.
/// The database remains authoritative for access, status, rules, and point caps.
class SupabaseCredixRepository {
  SupabaseCredixRepository([SupabaseClient? client])
      : _client = client ?? SupabaseConfig.client;

  final SupabaseClient _client;

  String get _userId {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const AuthException('Sign in to continue.');
    return userId;
  }

  String newObjectPath(String extension) => '$_userId/${_newUuid()}.$extension';

  Future<List<Certificate>> studentCertificates() async {
    final rows = await _client
        .from('certificates')
        .select('*,review_decisions(reason,created_at),point_ledger(points,entry_type)')
        .eq('student_user_id', _userId)
        .order('created_at', ascending: false);
    return rows.map((row) => _certificate(_map(row))).toList();
  }

  Future<Map<String, dynamic>> studentAssignedAdvisor() async =>
      _map(await _client.rpc('student_assigned_advisor'));

  Future<void> uploadAndSubmit({
    required PlatformFile file,
    required String objectPath,
    required String title,
    required String activityType,
    required ActivityGroup group,
    required DateTime activityDate,
  }) async {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const FormatException('The selected file could not be read. Please select it again.');
    }
    if (bytes.lengthInBytes > 15728640) {
      throw const FormatException('The file is larger than the 15 MB limit.');
    }
    final extension = file.extension?.toLowerCase();
    final mime = switch (extension) {
      'pdf' => 'application/pdf',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      _ => null,
    };
    if (mime == null) {
      throw const FormatException('Choose a PDF, JPG, or PNG certificate.');
    }

    try {
      await _client.storage.from('certificates').uploadBinary(
            objectPath,
            bytes,
            fileOptions: FileOptions(contentType: mime, upsert: false),
          );
    } on StorageException catch (error) {
      // An exact retry after a lost response may find the original object.
      // The submit RPC checks owner, file metadata, and exact request fields.
      if (error.statusCode != '409') rethrow;
    }

    await _client.rpc('submit_certificate', params: {
      'p_object_path': objectPath,
      'p_title': title.trim(),
      'p_activity_type': activityType.trim(),
      'p_activity_group': _groupDatabaseValue(group),
      'p_activity_date': _dateOnly(activityDate),
    });
  }

  Future<List<ReviewQueueRecord>> advisorReviewQueue() async {
    final result = await _client.rpc('advisor_review_queue', params: {
      'p_limit': 100,
      'p_offset': 0,
    });
    final rows = _map(result)['rows'] as List<dynamic>? ?? const [];
    return rows.map((value) {
      final row = _map(value);
      final certificate = _certificate(row);
      return ReviewQueueRecord(
        certificate: certificate,
        studentName: row['student_name'] as String? ?? 'Student',
        rollNumber: row['roll_number'] as String? ?? '',
        batch: '${row['batch_start_year'] ?? ''}-${row['batch_end_year'] ?? ''}',
        objectPath: row['object_path'] as String? ?? '',
        cycleId: row['academic_cycle_id'] as String? ?? '',
      );
    }).toList();
  }

  ReviewQueueRecord adminReviewRecord(Map<String, dynamic> row) =>
      ReviewQueueRecord(
        certificate: _certificate(row),
        studentName: row['student_name'] as String? ?? 'Student',
        rollNumber: row['roll_number'] as String? ?? '',
        batch: '${row['batch_start_year'] ?? ''}-${row['batch_end_year'] ?? ''}',
        objectPath: row['object_path'] as String? ?? '',
        cycleId: row['academic_cycle_id'] as String? ?? '',
      );

  Future<List<ActivityRuleRecord>> activeRules({String? cycleId}) async {
    final selectedCycleId = cycleId ?? await _activeCycleId();
    if (selectedCycleId == null || selectedCycleId.isEmpty) return const [];
    final rows = await _client
        .from('activity_rules')
        .select('id,code,name,activity_group,points')
        .eq('academic_cycle_id', selectedCycleId)
        .eq('is_active', true)
        .order('name');
    return rows.map((value) {
      final row = _map(value);
      return ActivityRuleRecord(
        id: row['id'] as String,
        code: row['code'] as String,
        name: row['name'] as String,
        group: _groupFromDatabase(row['activity_group'] as String),
        points: row['points'] as int,
      );
    }).toList();
  }

  Future<String?> _activeCycleId() async {
    final cycle = await _client
        .from('academic_cycles')
        .select('id')
        .eq('is_active', true)
        .maybeSingle();
    return cycle?['id'] as String?;
  }

  Future<Map<String, dynamic>> reviewCertificate({
    required String certificateId,
    required String action,
    required String reason,
    String? activityRuleId,
    int? points,
  }) async {
    final result = await _client.rpc('review_certificate', params: {
      'p_certificate_id': certificateId,
      'p_action': action,
      'p_reason': reason.trim(),
      'p_activity_rule_id': activityRuleId,
      'p_points': points,
    });
    return _map(result);
  }

  Future<String> signedCertificateUrl(String objectPath) =>
      _client.storage.from('certificates').createSignedUrl(objectPath, 60);

  Future<Map<String, dynamic>> studentPointsSummary() async {
    final result = await _client.rpc('student_points_summary');
    return _map(result);
  }

  Future<List<Map<String, dynamic>>> advisorRoster({
    int limit = 100,
    int offset = 0,
  }) async {
    final result = await _client.rpc('advisor_student_roster', params: {
      'p_limit': limit,
      'p_offset': offset,
    });
    return ((_map(result)['rows'] as List<dynamic>?) ?? const [])
        .map(_map)
        .toList();
  }

  Future<Map<String, dynamic>> advisorStudentDetail(String studentId) async {
    final result = await _client.rpc('advisor_student_detail', params: {
      'p_student_user_id': studentId,
    });
    return _map(result);
  }

  Certificate _certificate(Map<String, dynamic> row) {
    final extracted = row['extracted_fields'] is Map
        ? _map(row['extracted_fields'])
        : const <String, dynamic>{};
    final reviews = (row['review_decisions'] as List<dynamic>?) ?? const [];
    final sortedReviews = reviews.map(_map).toList()
      ..sort((a, b) => (b['created_at'] as String? ?? '').compareTo(
          a['created_at'] as String? ?? ''));
    final ledger = (row['point_ledger'] as List<dynamic>?) ?? const [];
    final awarded = ledger
        .map(_map)
        .where((item) => item['entry_type'] == 'award')
        .fold<int>(0, (sum, item) => sum + ((item['points'] as num?)?.toInt() ?? 0));
    final flags = (row['flag_reasons'] as List<dynamic>?)
        ?.map((reason) => reason.toString())
        .toList();
    final status = switch (row['status'] as String? ?? 'submitted') {
      'flagged' => CertificateStatus.flagged,
      'auto_approved' || 'approved' => CertificateStatus.reviewed,
      'rejected' || 'revoked' || 'needs_resubmission' => CertificateStatus.rejected,
      _ => CertificateStatus.pending,
    };
    final path = row['object_path'] as String? ?? '';
    final confidence = (row['extraction_confidence'] as num?)?.toDouble();
    final reason = sortedReviews.isEmpty
        ? null
        : sortedReviews.first['reason'] as String?;
    return Certificate(
      id: row['id'] as String? ?? '',
      studentId: row['student_user_id'] as String? ?? '',
      title: row['title'] as String? ?? '',
      activityType: (row['claimed_activity_type'] ?? row['activity_type']) as String? ?? '',
      group: _groupFromDatabase((row['claimed_group'] ?? row['activity_group']) as String? ?? 'group_i'),
      uploadDate: row['activity_date'] as String? ?? '',
      status: status,
      fileName: path.split('/').last,
      extractedFields: ExtractedFields(
        detectedType: extracted['detected_type'] as String? ?? 'Not processed',
        issuer: extracted['issuer'] as String? ?? 'Not processed',
        duration: extracted['duration'] as String? ?? 'Not processed',
        grade: extracted['grade'] as String? ?? 'Not processed',
        completionDate: extracted['completion_date'] as String? ?? 'Not processed',
      ),
      flagReason: flags == null || flags.isEmpty ? reason : flags.join(', '),
      rejectReason: status == CertificateStatus.rejected ? reason : null,
      pointsAwarded: awarded,
      pointsIfTrusted: 0,
      confidencePercent: confidence == null ? 0 : (confidence * 100).round(),
      reasonType: flags?.join(', '),
    );
  }

  static Map<String, dynamic> _map(dynamic value) =>
      Map<String, dynamic>.from(value as Map);

  static ActivityGroup _groupFromDatabase(String value) => switch (value) {
        'group_ii' => ActivityGroup.groupII,
        'group_iii' => ActivityGroup.groupIII,
        _ => ActivityGroup.groupI,
      };

  static String _groupDatabaseValue(ActivityGroup value) => switch (value) {
        ActivityGroup.groupI => 'group_i',
        ActivityGroup.groupII => 'group_ii',
        ActivityGroup.groupIII => 'group_iii',
      };

  static String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  static String _newUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
