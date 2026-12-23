import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_auth_repository.dart';
import '../models/admin_user.dart';

class PendingAccount {
  const PendingAccount({
    required this.userId,
    required this.email,
    required this.displayName,
    required this.requestedAt,
  });

  final String userId;
  final String email;
  final String displayName;
  final DateTime requestedAt;
}

class DepartmentOption {
  const DepartmentOption({
    required this.id,
    required this.code,
    required this.name,
  });

  final String id;
  final String code;
  final String name;
}

abstract interface class PendingAccountRepository {
  Future<List<PendingAccount>> loadPendingAccounts();
  Future<List<DepartmentOption>> loadDepartments(AdminUser actor);
  Future<void> approveStudent({
    required PendingAccount account,
    required String displayName,
    required String departmentCode,
    required String rollNumber,
    required int batchStartYear,
    required int batchEndYear,
    required String entryType,
  });
  Future<void> approveAdvisor({
    required PendingAccount account,
    required String displayName,
    required String departmentCode,
    String? employeeCode,
  });
  Future<void> reject(PendingAccount account, String reason);
}

class SupabasePendingAccountRepository implements PendingAccountRepository {
  SupabasePendingAccountRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<List<PendingAccount>> loadPendingAccounts() async {
    try {
      final rows = (await _client.rpc('pending_account_requests')) as List;
      return rows.map((raw) {
        final row = Map<String, dynamic>.from(raw as Map);
        return PendingAccount(
          userId: row['user_id'] as String,
          email: row['email'] as String? ?? '',
          displayName: row['display_name'] as String? ?? '',
          requestedAt: DateTime.parse(row['requested_at'] as String),
        );
      }).toList();
    } on PostgrestException catch (error) {
      throw AdminAuthException(_friendlyMessage(error));
    }
  }

  @override
  Future<List<DepartmentOption>> loadDepartments(AdminUser actor) async {
    final query = _client.from('departments').select('id,code,name');
    final rows =
        actor.role == AdminRole.departmentAdmin && actor.departmentId != null
            ? await query.eq('id', actor.departmentId!).order('name')
            : await query.order('name');
    return rows
        .map((row) => DepartmentOption(
              id: row['id'] as String,
              code: row['code'] as String,
              name: row['name'] as String,
            ))
        .toList();
  }

  @override
  Future<void> approveStudent({
    required PendingAccount account,
    required String displayName,
    required String departmentCode,
    required String rollNumber,
    required int batchStartYear,
    required int batchEndYear,
    required String entryType,
  }) async {
    try {
      await _client.rpc('approve_pending_account', params: {
        'p_entry': {
          'email': account.email,
          'display_name': displayName,
          'role': 'student',
          'department_code': departmentCode,
          'roll_number': rollNumber,
          'batch_start_year': batchStartYear,
          'batch_end_year': batchEndYear,
          'entry_type': entryType,
        },
      });
    } on PostgrestException catch (error) {
      throw AdminAuthException(_friendlyMessage(error));
    }
  }

  @override
  Future<void> approveAdvisor({
    required PendingAccount account,
    required String displayName,
    required String departmentCode,
    String? employeeCode,
  }) async {
    try {
      await _client.rpc('approve_pending_account', params: {
        'p_entry': {
          'email': account.email,
          'display_name': displayName,
          'role': 'advisor',
          'department_code': departmentCode,
          'employee_code': employeeCode?.trim(),
        },
      });
    } on PostgrestException catch (error) {
      throw AdminAuthException(_friendlyMessage(error));
    }
  }

  @override
  Future<void> reject(PendingAccount account, String reason) async {
    try {
      await _client.rpc('reject_pending_account', params: {
        'p_email': account.email,
        'p_reason': reason,
      });
    } on PostgrestException catch (error) {
      throw AdminAuthException(_friendlyMessage(error));
    }
  }

  String _friendlyMessage(PostgrestException error) {
    if (error.code == '42501') {
      return 'Your account does not have permission to manage these requests.';
    }
    if (error.message.contains('ROSTER_') ||
        error.message.contains('PENDING_')) {
      return error.message;
    }
    return 'The request could not be completed. Check the information and try again.';
  }
}

class MockPendingAccountRepository implements PendingAccountRepository {
  @override
  Future<List<PendingAccount>> loadPendingAccounts() async => const [];

  @override
  Future<List<DepartmentOption>> loadDepartments(AdminUser actor) async =>
      const [];

  @override
  Future<void> approveStudent({
    required PendingAccount account,
    required String displayName,
    required String departmentCode,
    required String rollNumber,
    required int batchStartYear,
    required int batchEndYear,
    required String entryType,
  }) async {}

  @override
  Future<void> approveAdvisor({
    required PendingAccount account,
    required String displayName,
    required String departmentCode,
    String? employeeCode,
  }) async {}

  @override
  Future<void> reject(PendingAccount account, String reason) async {}
}
