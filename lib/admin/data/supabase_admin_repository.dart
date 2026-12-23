import 'package:supabase_flutter/supabase_flutter.dart';

import '../../backend/supabase_config.dart';

class SupabaseAdminRepository {
  SupabaseAdminRepository([SupabaseClient? client])
      : _client = client ?? SupabaseConfig.client;

  final SupabaseClient _client;

  Future<Map<String, dynamic>> dashboardSummary() async =>
      _map(await _client.rpc('admin_dashboard_summary'));

  Future<Map<String, dynamic>> importRoster(List<Map<String, dynamic>> rows) async =>
      _map(await _client.rpc('import_provisioning_roster', params: {
        'p_rows': rows,
      }));

  Future<Map<String, dynamic>> students({
    String search = '',
    int limit = 100,
    int offset = 0,
  }) async => _map(await _client.rpc('admin_student_directory', params: {
        'p_search': search,
        'p_limit': limit,
        'p_offset': offset,
      }));

  Future<Map<String, dynamic>> roster({String search = '', int limit = 100, int offset = 0}) async =>
      _map(await _client.rpc('admin_roster_directory', params: {
        'p_search': search,
        'p_limit': limit,
        'p_offset': offset,
      }));

  Future<Map<String, dynamic>> studentAdvisorOptions(String studentUserId) async =>
      _map(await _client.rpc('admin_student_advisor_options', params: {
        'p_student_user_id': studentUserId,
      }));

  Future<void> setStudentAdvisor({
    required String studentUserId,
    required String? advisorUserId,
  }) async {
    await _client.rpc('admin_set_student_advisor', params: {
      'p_student_user_id': studentUserId,
      'p_advisor_user_id': advisorUserId,
    });
  }

  Future<Map<String, dynamic>> submissions({
    String? status,
    int limit = 100,
    int offset = 0,
  }) async => _map(await _client.rpc('admin_submission_queue', params: {
        'p_status': status,
        'p_limit': limit,
        'p_offset': offset,
      }));

  Future<Map<String, dynamic>> auditLog({int limit = 100, int offset = 0}) async =>
      _map(await _client.rpc('admin_audit_log', params: {
        'p_limit': limit,
        'p_offset': offset,
      }));

  Future<List<Map<String, dynamic>>> activityRules() async {
    final rows = await _client
        .from('activity_rules')
        .select('id,code,name,activity_group,points,is_active,academic_cycle_id')
        .order('name');
    return rows.map(_map).toList();
  }

  Future<List<Map<String, dynamic>>> academicCycles() async {
    final result = await _client.rpc('admin_academic_cycles');
    return ((_map(result)['rows'] as List<dynamic>?) ?? const [])
        .map(_map)
        .toList();
  }

  Future<Map<String, dynamic>> saveAcademicCycle({
    String? id,
    required String name,
    required DateTime startsOn,
    required DateTime endsOn,
    required int batchStartYear,
    required int batchEndYear,
    required bool active,
    int regularTotalCap = 120,
    int regularGroupCap = 40,
    int lateralTotalCap = 90,
    int lateralGroupCap = 30,
  }) async => _map(await _client.rpc('admin_set_cohort_academic_cycle', params: {
        'p_cycle_id': id,
        'p_name': name,
        'p_starts_on': _date(startsOn),
        'p_ends_on': _date(endsOn),
        'p_batch_start_year': batchStartYear,
        'p_batch_end_year': batchEndYear,
        'p_is_active': active,
        'p_regular_total_cap': regularTotalCap,
        'p_regular_group_cap': regularGroupCap,
        'p_lateral_total_cap': lateralTotalCap,
        'p_lateral_group_cap': lateralGroupCap,
      }));

  Future<Map<String, dynamic>> saveActivityRule({
    String? id,
    required String cycleId,
    required String code,
    required String name,
    required String group,
    required int points,
    required bool active,
  }) async => _map(await _client.rpc('admin_save_activity_rule', params: {
        'p_rule_id': id,
        'p_cycle_id': cycleId,
        'p_code': code,
        'p_name': name,
        'p_activity_group': group,
        'p_points': points,
        'p_is_active': active,
      }));

  Future<Map<String, dynamic>> portalSyncQueue({int limit = 100}) async =>
      _map(await _client.rpc('admin_portal_sync_queue', params: {
        'p_limit': limit,
      }));

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  static Map<String, dynamic> _map(dynamic value) =>
      Map<String, dynamic>.from(value as Map);
}
