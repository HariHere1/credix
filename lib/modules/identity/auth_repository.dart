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

  Future<void> signOut();
}

class IdentityAuthException implements Exception {
  const IdentityAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
