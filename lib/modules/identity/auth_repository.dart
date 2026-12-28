import 'identity_account.dart';

abstract interface class AuthRepository {
  Stream<IdentityAccount?> get sessionChanges;

  Future<IdentityAccount?> restoreSession();

  Future<IdentityAccount> signIn({
    required String email,
    required String password,
    required IdentityRole expectedRole,
  });

  Future<void> register({
    required String email,
    required String password,
    required String fullName,
  });

  Future<void> sendPasswordResetCode(String email);

  /// Signs the user in with a recovery session if the code is valid.
  Future<void> verifyPasswordResetCode({
    required String email,
    required String code,
  });

  /// Saves the new password, then signs out of every session.
  Future<void> updatePassword(String newPassword);

  Future<void> signOut();
}

class IdentityAuthException implements Exception {
  const IdentityAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
