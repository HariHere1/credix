import 'package:flutter/material.dart';
import '../../modules/identity/auth_repository.dart';
import '../../modules/identity/identity_account.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';
import '../../widgets/brand_mark.dart';

class LoginScreen extends StatefulWidget {
  final AuthRepository repository;
  final bool initialAdvisorRole;

  const LoginScreen({required this.repository, super.key, this.initialAdvisorRole = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _identifierCtrl;
  late final TextEditingController _passwordCtrl;
  bool _obscure = true;
  bool _submitting = false;
  late bool _advisorRole;

  @override
  void initState() {
    super.initState();
    _advisorRole = widget.initialAdvisorRole;
    _identifierCtrl = TextEditingController();
    _passwordCtrl = TextEditingController();
  }

  Future<void> _login() async {
    if (_identifierCtrl.text.trim().isEmpty || _passwordCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please fill in all fields.')),
      );
      return;
    }
    final email = _identifierCtrl.text.trim();
    if (!email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your college email address.')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await widget.repository.signIn(
        email: email,
        password: _passwordCtrl.text,
        expectedRole: _advisorRole ? IdentityRole.advisor : IdentityRole.student,
      );
    } on IdentityAuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not sign in. Check your connection and try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  void dispose() {
    _identifierCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.pagePadding,
            vertical: AppSpacing.lg,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              Center(child: BrandMark(size: 72)),
              SizedBox(height: AppSpacing.lg),
              Text('Your campus activity,\nin one place', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textPrimary, fontSize: 27, height: 1.12, fontWeight: FontWeight.w800, letterSpacing: -0.7)),
              SizedBox(height: AppSpacing.sm),
              Text('Sign in to follow certificates, reviews and points.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.4)),
              SizedBox(height: 28),
              Container(
                padding: EdgeInsets.all(5),
                decoration: BoxDecoration(color: AppColors.surface.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(999), border: Border.all(color: AppColors.whiteBorder, width: 1.5)),
                child: Row(children: [_roleButton('Student', false), _roleButton('Advisor', true)]),
              ),
              SizedBox(height: AppSpacing.lg),
              Card(
                color: AppColors.surface.withValues(alpha: 0.78),
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.lg + 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('College email', style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                      SizedBox(height: AppSpacing.sm),
                      TextFormField(
                        controller: _identifierCtrl,
                        decoration: InputDecoration(
                          hintText: 'name@college.edu',
                          prefixIcon: Icon(Icons.alternate_email_rounded, color: AppColors.textDisabled),
                          fillColor: AppColors.surfaceVariant,
                        ),
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                      ),
                      SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Password', style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                          TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ForgotPasswordScreen(repository: widget.repository, initialEmail: _identifierCtrl.text.trim()))), child: Text('Forgot password?')),
                        ],
                      ),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          hintText: 'Enter your password',
                          prefixIcon: Icon(Icons.lock_outline_rounded, color: AppColors.textDisabled),
                          fillColor: AppColors.surfaceVariant,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                      ),
                      SizedBox(height: AppSpacing.md),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
                        decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(14)),
                        child: Row(children: [
                          Container(width: 34, height: 34, decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)), child: Icon(Icons.bolt_rounded, color: AppColors.accentLight, size: 20)),
                          SizedBox(width: AppSpacing.sm),
                          Expanded(child: Text('Track every certificate and activity point in one place.', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.textSecondary, fontSize: 13))),
                        ]),
                      ),
                      SizedBox(height: AppSpacing.lg),
                      SizedBox(
                        height: 58,
                        child: ElevatedButton.icon(
                          onPressed: _submitting ? null : _login,
                          icon: Icon(Icons.arrow_forward_rounded, color: Colors.white),
                          label: Text(_submitting ? 'Signing in…' : 'Sign in'),
                          iconAlignment: IconAlignment.end,
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.buttonPrimaryStrong, foregroundColor: AppColors.onButtonPrimary, textStyle: TextStyle(fontFamily: 'DMSans', fontSize: 17, fontWeight: FontWeight.w700), shape: StadiumBorder()),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("Don't have an account? ", style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RegisterScreen(repository: widget.repository))),
                    child: Text('Register', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleButton(String label, bool advisor) {
    final selected = _advisorRole == advisor;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _advisorRole = advisor;
          _identifierCtrl.clear();
          _passwordCtrl.clear();
        }),
        child: AnimatedContainer(
          duration: Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: selected ? [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))] : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(advisor ? Icons.badge_outlined : Icons.school_outlined, size: 19, color: selected ? AppColors.onAccent : AppColors.textSecondary),
              SizedBox(width: AppSpacing.sm),
              Text(label, textAlign: TextAlign.center, style: TextStyle(color: selected ? AppColors.onAccent : AppColors.textSecondary, fontSize: 15, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}
