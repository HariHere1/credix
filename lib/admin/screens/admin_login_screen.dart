import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/admin_session.dart';
import '../models/admin_user.dart';
import '../data/admin_auth_repository.dart';
import '../widgets/admin_card.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({required this.repository, super.key});

  final AdminAuthRepository repository;

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  AdminRole _role = AdminRole.superAdmin;
  bool _locked = false;
  String? _error;
  bool _submitting = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() {
        _locked = true;
        _error = 'Enter both email and password.';
      });
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
      _locked = false;
    });
    try {
      final user = await widget.repository.signIn(
        _email.text.trim(),
        _password.text,
        _role,
      );
      if (!mounted) return;
      AdminSession.instance.signIn(user);
      context.go('/dashboard');
    } on AdminAuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not sign in. Check your connection.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: AdminCard(
              padding: const EdgeInsets.all(32),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                const _Brand(),
                const SizedBox(height: 28),
                Text('Admin sign in', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text('SJCET Palai 2024 Scheme · Administration portal', style: TextStyle(color: Color(0xFF68736C))),
                const SizedBox(height: 24),
                TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
                const SizedBox(height: 14),
                TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder())),
                const SizedBox(height: 14),
                if (widget.repository.isDemo)
                  DropdownButtonFormField<AdminRole>(initialValue: _role, decoration: const InputDecoration(labelText: 'Demo role', border: OutlineInputBorder()), items: AdminRole.values.map((r) => DropdownMenuItem(value: r, child: Text(r.label))).toList(), onChanged: (r) => setState(() => _role = r ?? _role)),
                if (_error != null || _locked) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error ?? 'Sign in is locked.', style: const TextStyle(color: Color(0xFFCE2025)))),
                const SizedBox(height: 20),
                SizedBox(width: double.infinity, child: FilledButton(onPressed: _submitting ? null : _signIn, child: Text(_submitting ? 'Signing in…' : 'Sign in'))),
                const SizedBox(height: 12),
                Text(widget.repository.isDemo ? 'Demo access · no account registration' : 'Sign in with your assigned administrator account', style: const TextStyle(fontSize: 12, color: Color(0xFF68736C))),
              ]),
            ),
          ),
        ),
      );
}

class _Brand extends StatelessWidget {
  const _Brand();
  @override
  Widget build(BuildContext context) => Row(children: [ClipRRect(borderRadius: BorderRadius.circular(11), child: Image.asset('assets/brand/credix_logo.png', width: 38, height: 38, fit: BoxFit.cover)), const SizedBox(width: 10), const Text('CREDIX', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.4))]);
}
