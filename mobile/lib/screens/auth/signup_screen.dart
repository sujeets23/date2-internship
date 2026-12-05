import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class SignUpScreen extends StatefulWidget {
  final AppState appState;
  final VoidCallback onBack;
  final VoidCallback onLogin;

  const SignUpScreen({
    super.key,
    required this.appState,
    required this.onBack,
    required this.onLogin,
  });

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _serverError;
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _nameError = null;
      _emailError = null;
      _passwordError = null;
      _serverError = null;
    });

    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (name.isEmpty) {
      setState(() => _nameError = 'Enter your first name');
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _emailError = 'Enter a valid email address');
      return;
    }
    if (password.length < 8) {
      setState(() => _passwordError = 'Password must be at least 8 characters');
      return;
    }

    setState(() => _loading = true);
    try {
      final res = await widget.appState.api.post('/api/auth/register', {
        'firstName': name,
        'email': email,
        'password': password,
      });
      final user = Date2User.fromJson(res['user'] as Map<String, dynamic>);
      await widget.appState.setSession(res['token'] as String, user);
    } on ApiException catch (e) {
      setState(() => _serverError = e.message);
    } catch (_) {
      setState(() => _serverError = 'Unable to connect to Date² server.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Date2TopBar(
              leading: Date2IconButton(
                icon: Icons.arrow_back_rounded,
                onTap: widget.onBack,
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: Date2Spacing.s16),
                    Text('Sign up', style: Date2Type.title()),
                    const SizedBox(height: Date2Spacing.s8),
                    Text('A little about you to get started.', style: Date2Type.body(Date2Colors.muted)),
                    const SizedBox(height: Date2Spacing.s24),
                    if (_serverError != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(Date2Spacing.s12),
                        decoration: BoxDecoration(
                          color: Date2Colors.dangerSoft,
                          borderRadius: BorderRadius.circular(Date2Radius.r12),
                        ),
                        child: Text(_serverError!, style: Date2Type.small(Date2Colors.danger)),
                      ),
                      const SizedBox(height: Date2Spacing.s16),
                    ],
                    Date2TextField(
                      label: 'First name',
                      hint: 'Your first name',
                      controller: _nameCtrl,
                      errorText: _nameError,
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    Date2TextField(
                      label: 'Email',
                      hint: 'you@example.com',
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      errorText: _emailError,
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    Date2TextField(
                      label: 'Password',
                      hint: 'At least 8 characters',
                      controller: _passwordCtrl,
                      obscureText: true,
                      errorText: _passwordError,
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Date2Button(
                      label: 'Create account',
                      loading: _loading,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    Center(
                      child: RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: Date2Type.small(Date2Colors.muted),
                          children: [
                            const TextSpan(text: 'By signing up, you agree to our '),
                            TextSpan(
                              text: 'Terms',
                              style: Date2Type.small(Date2Colors.link).copyWith(fontWeight: FontWeight.w600),
                            ),
                            const TextSpan(text: ' and '),
                            TextSpan(
                              text: 'Privacy Policy',
                              style: Date2Type.small(Date2Colors.link).copyWith(fontWeight: FontWeight.w600),
                            ),
                            const TextSpan(text: '.'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Center(
                      child: GestureDetector(
                        onTap: widget.onLogin,
                        child: RichText(
                          text: TextSpan(
                            style: Date2Type.small(Date2Colors.muted),
                            children: [
                              const TextSpan(text: 'Already a user? '),
                              TextSpan(
                                text: 'Log in',
                                style: Date2Type.small(Date2Colors.link).copyWith(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
