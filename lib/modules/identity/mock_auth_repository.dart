import 'dart:async';

import '../../data/mock_data.dart';
import 'auth_repository.dart';
import 'identity_account.dart';

class MockAuthRepository implements AuthRepository {
  final _changes = StreamController<IdentityAccount?>.broadcast();
  IdentityAccount? _current;

  @override
  Stream<IdentityAccount?> get sessionChanges => _changes.stream;

  @override
  Future<IdentityAccount?> restoreSession() async => _current;

  @override
  Future<IdentityAccount> signIn({
    required String email,
    required String password,
    required IdentityRole expectedRole,
  }) async {
    final student = kMockStudents.where((person) =>
        person.email.toLowerCase() == email.trim().toLowerCase() &&
        person.password == password).firstOrNull;
    if (student != null) {
      _current = IdentityAccount(
        userId: student.id,
        email: student.email,
        displayName: student.name,
        role: IdentityRole.student,
        status: 'active',
        isDemo: true,
      );
    } else if (email.trim().toLowerCase() == kMockAdvisor.email.toLowerCase() &&
        password == kMockAdvisor.password) {
      _current = IdentityAccount(
        userId: kMockAdvisor.id,
        email: kMockAdvisor.email,
        displayName: kMockAdvisor.name,
        role: IdentityRole.advisor,
        status: 'active',
        isDemo: true,
      );
    } else {
      throw const IdentityAuthException(
        'Email or password is incorrect. Use the sample demo account.',
      );
    }
    if (_current!.role != expectedRole) {
      _current = null;
      throw const IdentityAuthException(
        'Choose the role assigned to this demo account.',
      );
    }
    _changes.add(_current);
    return _current!;
  }

  @override
  Future<void> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    throw const IdentityAuthException(
      'Registration needs a connected Supabase project. Use a demo account.',
    );
  }

  @override
  Future<void> sendPasswordResetCode(String email) async => _noRecovery();

  @override
  Future<void> verifyPasswordResetCode({
    required String email,
    required String code,
  }) async => _noRecovery();

  @override
  Future<void> updatePassword(String newPassword) async => _noRecovery();

  Never _noRecovery() => throw const IdentityAuthException(
        'Password reset needs a connected Supabase project.',
      );

  @override
  Future<void> signOut() async {
    _current = null;
    _changes.add(null);
  }

  void dispose() => _changes.close();
}
