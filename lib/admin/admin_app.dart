import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../backend/supabase_config.dart';
import 'admin_router.dart';
import 'admin_theme.dart';
import 'data/admin_auth_repository.dart';
import 'data/pending_account_repository.dart';
import 'models/admin_session.dart';

class CredixAdminApp extends StatefulWidget {
  const CredixAdminApp({super.key});

  @override
  State<CredixAdminApp> createState() => _CredixAdminAppState();
}

class _CredixAdminAppState extends State<CredixAdminApp> {
  late final AdminAuthRepository _authRepository = SupabaseConfig.isConfigured
      ? SupabaseAdminAuthRepository(SupabaseConfig.client)
      : MockAdminAuthRepository();
  late final PendingAccountRepository _pendingAccounts =
      SupabaseConfig.isConfigured
          ? SupabasePendingAccountRepository(SupabaseConfig.client)
          : MockPendingAccountRepository();
  late final GoRouter _router = createAdminRouter(
    authRepository: _authRepository,
    pendingAccounts: _pendingAccounts,
  );
  StreamSubscription? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = _authRepository.sessionChanges.listen((user) {
      if (user == null) {
        AdminSession.instance.signOut();
      } else {
        AdminSession.instance.signIn(user);
      }
    });
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final user = await _authRepository.restoreSession();
      if (user == null) {
        AdminSession.instance.signOut();
      } else {
        AdminSession.instance.signIn(user);
      }
    } catch (_) {
      await _authRepository.signOut();
      AdminSession.instance.signOut();
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Credix Admin',
        debugShowCheckedModeBanner: false,
        theme: buildAdminTheme(),
        routerConfig: _router,
      );
}
