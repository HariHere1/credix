import 'dart:async';

import 'package:flutter/material.dart';

import '../../modules/identity/auth_repository.dart';
import '../../theme/app_spacing.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    required this.repository,
    this.initialEmail = '',
    super.key,
  });

  final AuthRepository repository;
  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _emailCtrl = TextEditingController(text: widget.initialEmail);
  final _codeCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _codeSent = false;
  bool _verified = false;
  bool _done = false;
  bool _busy = false;
  bool _obscure = true;
  int _cooldown = 0;
  Timer? _timer;

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on IdentityAuthException catch (error) {
      _show(error.message);
    } catch (_) {
      _show('Something went wrong. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    final email = _emailCtrl.text.trim();
    if (!email.contains('@')) {
      _show('Enter your college email address.');
      return;
    }
    await _run(() async {
      await widget.repository.sendPasswordResetCode(email);
      if (!mounted) return;
      setState(() => _codeSent = true);
      _startCooldown();
      _show('If an account exists, a code has been sent.');
    });
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _cooldown--);
      if (_cooldown <= 0) timer.cancel();
    });
  }

  Future<void> _reset() async {
    if (!_verified && _codeCtrl.text.trim().isEmpty) {
      _show('Enter the code from your email.');
      return;
    }
    if (_pwCtrl.text.length < 6) {
      _show('Use a password with at least 6 characters.');
      return;
    }
    if (_pwCtrl.text != _confirmCtrl.text) {
      _show('Passwords do not match.');
      return;
    }
    await _run(() async {
      // A code works only once, so skip this step when retrying.
      if (!_verified) {
        await widget.repository.verifyPasswordResetCode(
          email: _emailCtrl.text.trim(),
          code: _codeCtrl.text.trim(),
        );
        _verified = true;
      }
      await widget.repository.updatePassword(_pwCtrl.text);
      _done = true;
      if (!mounted) return;
      _show('Password changed. Sign in with your new password.');
      Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    // Leaving after verification must not keep the user signed in.
    if (_verified && !_done) {
      unawaited(widget.repository.signOut());
    }
    _timer?.cancel();
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _pwCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          children: [
            Text(_codeSent
                ? 'Enter the code from your email and choose a new password.'
                : 'Enter your college email to get a reset code.'),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _emailCtrl,
              enabled: !_codeSent,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'College email'),
            ),
            if (_codeSent) ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _codeCtrl,
                enabled: !_verified,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Code'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _pwCtrl,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'New password',
                  suffixIcon: IconButton(
                    icon: Icon(_obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _confirmCtrl,
                obscureText: _obscure,
                decoration:
                    const InputDecoration(labelText: 'Confirm password'),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _busy ? null : (_codeSent ? _reset : _sendCode),
              child: Text(_busy
                  ? 'Please wait…'
                  : (_codeSent ? 'Reset password' : 'Send code')),
            ),
            if (_codeSent && !_verified)
              TextButton(
                onPressed: _busy || _cooldown > 0 ? null : _sendCode,
                child: Text(
                    _cooldown > 0 ? 'Resend in ${_cooldown}s' : 'Resend code'),
              ),
          ],
        ),
      ),
    );
  }
}
