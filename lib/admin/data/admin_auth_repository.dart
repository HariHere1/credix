import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/admin_user.dart';

abstract interface class AdminAuthRepository {
  bool get isDemo;
  Stream<AdminUser?> get sessionChanges;
  Future<AdminUser?> restoreSession();
  Future<AdminUser> signIn(String email, String password, AdminRole demoRole);
  Future<void> signOut();
}

class AdminAuthException implements Exception {
  const AdminAuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

class SupabaseAdminAuthRepository implements AdminAuthRepository {
  SupabaseAdminAuthRepository(this._client);
  final SupabaseClient _client;

  @override
  bool get isDemo => false;

  @override
  Stream<AdminUser?> get sessionChanges =>
      _client.auth.onAuthStateChange.asyncMap((state) async {
        final user = state.session?.user;
        if (user == null) return null;
        try {
          return await _loadAdmin(user);
        } catch (_) {
          await _client.auth.signOut();
          return null;
        }
      });

  @override
  Future<AdminUser?> restoreSession() async {
    final user = _client.auth.currentUser;
    return user == null ? null : _loadAdmin(user);
  }

  @override
  Future<AdminUser> signIn(
      String email, String password, AdminRole demoRole) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) throw const AdminAuthException('Sign-in failed.');
      return await _loadAdmin(user);
    } on AdminAuthException {
      await _client.auth.signOut();
      rethrow;
    } on AuthException catch (error) {
      throw AdminAuthException(_friendlyAuthMessage(error.message));
    } on PostgrestException {
      await _client.auth.signOut();
      throw const AdminAuthException(
          'Could not verify administrator access. Check the backend setup.');
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  Future<AdminUser> _loadAdmin(User authUser) async {
    try {
      final profile = await _client
          .from('profiles')
          .select('role,status,email,display_name')
          .eq('id', authUser.id)
          .maybeSingle();
      if (profile == null ||
          profile['role'] != 'admin' ||
          profile['status'] != 'active') {
        throw const AdminAuthException(
            'This account is not an active CREDIX administrator.');
      }

      final membership = await _client
          .from('admin_memberships')
          .select('role,department_id')
          .eq('user_id', authUser.id)
          .maybeSingle();
      if (membership == null) {
        throw const AdminAuthException(
            'This account has no administrator permissions.');
      }

      final role = switch (membership['role']) {
        'super_admin' => AdminRole.superAdmin,
        'department_admin' => AdminRole.departmentAdmin,
        'auditor' => AdminRole.auditor,
        _ => throw const AdminAuthException('Unsupported administrator role.'),
      };
      final departmentId = membership['department_id'] as String?;
      var department = 'All departments';
      if (departmentId != null) {
        final row = await _client
            .from('departments')
            .select('name')
            .eq('id', departmentId)
            .maybeSingle();
        department = row?['name'] as String? ?? 'Assigned department';
      }
      return AdminUser(
        userId: authUser.id,
        name: profile['display_name'] as String? ?? '',
        email: profile['email'] as String? ?? authUser.email ?? '',
        role: role,
        department: department,
        departmentId: departmentId,
        isDemo: false,
      );
    } on PostgrestException catch (error) {
      throw AdminAuthException(
        error.code == '42501'
            ? 'Administrator access could not be verified.'
            : 'Could not load administrator access. Check your connection.',
      );
    }
  }

  String _friendlyAuthMessage(String message) {
    final normalized = message.toLowerCase();
    if (normalized.contains('socketexception') ||
        normalized.contains('clientexception') ||
        normalized.contains('failed host lookup') ||
        normalized.contains('no address associated with hostname') ||
        normalized.contains('failed to fetch') ||
        normalized.contains('network request failed') ||
        normalized.contains('connection refused') ||
        normalized.contains('timed out')) {
      return 'Could not reach Supabase. Check your internet connection and project URL, then try again.';
    }
    if (normalized.contains('invalid login credentials')) {
      return 'The email or password is incorrect.';
    }
    if (normalized.contains('email not confirmed')) {
      return 'Confirm your email, then try signing in again.';
    }
    return message;
  }
}

class MockAdminAuthRepository implements AdminAuthRepository {
  final _changes = StreamController<AdminUser?>.broadcast();
  AdminUser? _current;

  @override
  bool get isDemo => true;
  @override
  Stream<AdminUser?> get sessionChanges => _changes.stream;
  @override
  Future<AdminUser?> restoreSession() async => _current;

  @override
  Future<AdminUser> signIn(
      String email, String password, AdminRole demoRole) async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw const AdminAuthException('Enter an email and password.');
    }
    _current = AdminUser(
      name: demoRole == AdminRole.superAdmin ? 'Dr. Anand R.' : 'Admin User',
      email: email.trim(),
      role: demoRole,
      isDemo: true,
    );
    _changes.add(_current);
    return _current!;
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _changes.add(null);
  }
}
