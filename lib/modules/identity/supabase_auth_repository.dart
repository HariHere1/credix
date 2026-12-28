import 'package:supabase_flutter/supabase_flutter.dart';

import '../../backend/supabase_config.dart';
import 'auth_repository.dart';
import 'identity_account.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  Stream<IdentityAccount?> get sessionChanges =>
      _client.auth.onAuthStateChange.asyncMap((state) async {
        final user = state.session?.user;
        if (user == null) return null;
        return _loadAccount(user);
      });

  @override
  Future<IdentityAccount?> restoreSession() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return _loadAccount(user);
  }

  @override
  Future<IdentityAccount> signIn({
    required String email,
    required String password,
    required IdentityRole expectedRole,
  }) async {
    try {
      final result = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = result.user;
      if (user == null) {
        throw const IdentityAuthException('Sign-in did not return an account.');
      }
      final account = await _loadAccount(user);
      if (account.isActive && account.role != expectedRole) {
        await _client.auth.signOut();
        throw const IdentityAuthException(
          'This account has a different role. Choose the role assigned to your account.',
        );
      }
      if (account.role == IdentityRole.admin) {
        await _client.auth.signOut();
        throw const IdentityAuthException(
          'Admin accounts must use the admin workspace.',
        );
      }
      return account;
    } on AuthException catch (error) {
      throw IdentityAuthException(_friendlyAuthMessage(error));
    } on PostgrestException catch (error) {
      throw IdentityAuthException(_friendlyProfileMessage(error));
    }
  }

  @override
  Future<void> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim()},
      );
    } on AuthException catch (error) {
      throw IdentityAuthException(_friendlyAuthMessage(error));
    }
  }

  @override
  Future<void> sendPasswordResetCode(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email.trim());
    } on AuthException catch (error) {
      throw IdentityAuthException(_friendlyAuthMessage(error));
    }
  }

  @override
  Future<void> verifyPasswordResetCode({
    required String email,
    required String code,
  }) async {
    try {
      await _client.auth.verifyOTP(
        email: email.trim(),
        token: code.trim(),
        type: OtpType.recovery,
      );
    } on AuthException catch (error) {
      throw IdentityAuthException(_friendlyAuthMessage(error));
    }
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
      await _client.auth.signOut(scope: SignOutScope.global);
    } on AuthException catch (error) {
      throw IdentityAuthException(_friendlyAuthMessage(error));
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  Future<IdentityAccount> _loadAccount(User user) async {
    try {
      final row = await _client
          .from('profiles')
          .select('role,status,email,display_name')
          .eq('id', user.id)
          .maybeSingle();
      if (row == null) {
        throw const IdentityAuthException(
          'Your account profile is not ready. Please try again shortly.',
        );
      }
      final role = identityRoleFromDatabase(row['role'] as String?);
      String? rollNumber;
      String? batch;
      String? department;
      if (role == IdentityRole.student && row['status'] == 'active') {
        final student = await _client
            .from('students')
            .select('roll_number,batch_start_year,batch_end_year,departments(name)')
            .eq('user_id', user.id)
            .maybeSingle();
        if (student != null) {
          rollNumber = student['roll_number'] as String?;
          batch = '${student['batch_start_year'] ?? ''}-${student['batch_end_year'] ?? ''}';
          department = _departmentName(student['departments']);
        }
      } else if (role == IdentityRole.advisor && row['status'] == 'active') {
        final advisor = await _client
            .from('advisors')
            .select('departments(name)')
            .eq('user_id', user.id)
            .maybeSingle();
        if (advisor != null) department = _departmentName(advisor['departments']);
      }
      return IdentityAccount(
        userId: user.id,
        email: (row['email'] as String?) ?? user.email ?? '',
        displayName: row['display_name'] as String? ?? '',
        role: role,
        status: row['status'] as String? ?? 'pending',
        rollNumber: rollNumber,
        batch: batch,
        department: department,
      );
    } on PostgrestException catch (error) {
      throw IdentityAuthException(_friendlyProfileMessage(error));
    }
  }

  String? _departmentName(dynamic embedded) {
    if (embedded is Map) return embedded['name'] as String?;
    if (embedded is List && embedded.isNotEmpty && embedded.first is Map) {
      return (embedded.first as Map)['name'] as String?;
    }
    return null;
  }

  String _friendlyAuthMessage(AuthException error) {
    final message = error.message.toLowerCase();
    if (_isConnectionError(message)) {
      return 'Could not reach Supabase. Check your internet connection and project URL, then try again.';
    }
    if (message.contains('invalid login credentials')) {
      return 'The email or password is incorrect.';
    }
    if (message.contains('email not confirmed')) {
      return 'Please confirm your email, then sign in again.';
    }
    if (message.contains('already registered')) {
      return 'An account already exists for this email. Try signing in.';
    }
    return error.message;
  }

  bool _isConnectionError(String message) =>
      message.contains('socketexception') ||
      message.contains('clientexception') ||
      message.contains('failed host lookup') ||
      message.contains('no address associated with hostname') ||
      message.contains('failed to fetch') ||
      message.contains('network request failed') ||
      message.contains('connection refused') ||
      message.contains('timed out');

  String _friendlyProfileMessage(PostgrestException error) {
    if (error.code == '42501') {
      return 'The account profile is not available yet. Please contact your faculty admin.';
    }
    return 'Could not load your account details. Check your connection and try again.';
  }
}

AuthRepository createSupabaseAuthRepository() =>
    SupabaseAuthRepository(SupabaseConfig.client);
