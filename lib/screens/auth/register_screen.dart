import 'package:flutter/material.dart';
import '../../modules/identity/auth_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({required this.repository, super.key});

  final AuthRepository repository;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  final _confirmPwCtrl = TextEditingController();
  bool _obscurePw = true;
  bool _obscureConfirm = true;
  bool _submitting = false;

  Future<void> _submit() async {
    if ([_nameCtrl, _emailCtrl, _pwCtrl, _confirmPwCtrl].any((c) => c.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Please fill in all fields.')));
      return;
    }
    if (!_emailCtrl.text.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Enter a valid college email address.')));
      return;
    }
    if (_pwCtrl.text != _confirmPwCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Passwords do not match.')));
      return;
    }
    setState(() => _submitting = true);
    try {
      await widget.repository.register(
        email: _emailCtrl.text.trim(),
        password: _pwCtrl.text,
        fullName: _nameCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account created. Your faculty admin must approve access.')),
      );
      Navigator.of(context).pop();
    } on IdentityAuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not create your account. Check your connection and try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _pwCtrl.dispose();
    _confirmPwCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.arrow_back)),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CREDIX', style: TextStyle(color: AppColors.textDisabled, fontSize: 12, letterSpacing: 1.2)),
                      Text('Register', style: TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ],
              ),
              SizedBox(height: AppSpacing.xl),
              Center(child: Container(width: 110, height: 4, decoration: BoxDecoration(color: AppColors.textPrimary, borderRadius: BorderRadius.circular(4)))),
              SizedBox(height: AppSpacing.xl),
              Text('Create your CREDIX account', style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w500)),
              SizedBox(height: 6),
              Text('Create an account with your college email. Access starts after faculty approval.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              SizedBox(height: AppSpacing.xl),
              TextFormField(controller: _nameCtrl, decoration: InputDecoration(labelText: 'Full Name')),
              SizedBox(height: AppSpacing.md),
              TextFormField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: 'College email')),
              SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _pwCtrl,
                obscureText: _obscurePw,
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePw ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: AppColors.textSecondary, size: 20),
                    onPressed: () => setState(() => _obscurePw = !_obscurePw),
                  ),
                ),
              ),
              SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _confirmPwCtrl,
                obscureText: _obscureConfirm,
                decoration: InputDecoration(
                  labelText: 'Confirm Password',
                  suffixIcon: IconButton(
                    icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: AppColors.textSecondary, size: 20),
                    onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                ),
              ),
              SizedBox(height: AppSpacing.xl),
              SizedBox(height: 50, child: ElevatedButton(onPressed: _submitting ? null : _submit, child: Text(_submitting ? 'Creating account…' : 'Create account'))),
              SizedBox(height: AppSpacing.md),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('Already have an account? Login'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
