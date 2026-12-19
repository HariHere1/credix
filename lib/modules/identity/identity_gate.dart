import 'dart:async';

import 'package:flutter/material.dart';

import '../../screens/advisor/advisor_shell.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/student/student_shell.dart';
import '../../models/student.dart';
import '../../models/advisor.dart';
import '../../data/mock_data.dart';
import '../../theme/app_colors.dart';
import 'auth_repository.dart';
import 'identity_account.dart';

class IdentityGate extends StatefulWidget {
  const IdentityGate({required this.repository, super.key});

  final AuthRepository repository;

  @override
  State<IdentityGate> createState() => _IdentityGateState();
}

class _IdentityGateState extends State<IdentityGate> {
  StreamSubscription<IdentityAccount?>? _subscription;
  IdentityAccount? _account;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _subscription = widget.repository.sessionChanges.listen(
      _setAccount,
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _error = error;
          _loading = false;
        });
      },
    );
    _restore();
  }

  Future<void> _restore() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final account = await widget.repository.restoreSession();
      _setAccount(account);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  void _setAccount(IdentityAccount? account) {
    if (!mounted) return;
    setState(() {
      _account = account;
      _error = null;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const _IdentityLoadingScreen();
    if (_error != null) {
      return _IdentityMessageScreen(
        title: 'Could not restore your session',
        message: _error.toString(),
        primaryLabel: 'Try again',
        onPrimary: _restore,
      );
    }
    final account = _account;
    if (account == null) return LoginScreen(repository: widget.repository);
    if (!account.isActive || account.role == IdentityRole.pending) {
      final title = account.status == 'suspended'
          ? 'Account access is paused'
          : 'Your account is awaiting approval';
      return _IdentityMessageScreen(
        title: title,
        message: account.status == 'suspended'
            ? 'Please contact your faculty administrator for help.'
            : 'Your college email is recognized. A faculty administrator must activate your account before you can continue.',
        primaryLabel: 'Check again',
        onPrimary: _restore,
        onSecondary: widget.repository.signOut,
        secondaryLabel: 'Sign out',
      );
    }
    return switch (account.role) {
      IdentityRole.student => StudentShell(
          student: account.isDemo
              ? getStudentById(account.userId) ?? kMockStudent
              : Student(
                  id: account.userId,
                  name: account.displayName,
                  rollNo: account.rollNumber ?? '',
                  email: account.email,
                  batch: account.batch ?? '',
                  department: account.department ?? '',
                  password: '',
                ),
          onSignOut: widget.repository.signOut,
          showDemoDataNotice: false,
        ),
      IdentityRole.advisor => AdvisorShell(
          advisor: account.isDemo
              ? kMockAdvisor
              : Advisor(
                  id: account.userId,
                  name: account.displayName,
                  email: account.email,
                  department: account.department ?? '',
                  password: '',
                ),
          onSignOut: widget.repository.signOut,
          showDemoDataNotice: !account.isDemo,
        ),
      _ => _IdentityMessageScreen(
          title: 'This account uses a different workspace',
          message: 'Sign in through the CREDIX workspace assigned to your role.',
          primaryLabel: 'Sign out',
          onPrimary: widget.repository.signOut,
        ),
    };
  }
}

class _IdentityLoadingScreen extends StatelessWidget {
  const _IdentityLoadingScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
}

class _IdentityMessageScreen extends StatelessWidget {
  const _IdentityMessageScreen({
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.onSecondary,
    this.secondaryLabel,
  });

  final String title;
  final String message;
  final String primaryLabel;
  final Future<void> Function() onPrimary;
  final Future<void> Function()? onSecondary;
  final String? secondaryLabel;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_user_outlined,
                        size: 48, color: AppColors.accent),
                    const SizedBox(height: 20),
                    Text(title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 23,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Text(message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppColors.textSecondary, height: 1.5)),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: onPrimary,
                        child: Text(primaryLabel),
                      ),
                    ),
                    if (onSecondary != null) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: onSecondary,
                        child: Text(secondaryLabel ?? 'Continue'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
