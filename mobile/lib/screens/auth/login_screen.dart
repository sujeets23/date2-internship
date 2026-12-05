import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class LoginScreen extends StatefulWidget {
  final AppState appState;
  final VoidCallback onBack;
  final VoidCallback onForgotPassword;
  final VoidCallback onSignUp;

  const LoginScreen({
    super.key,
    required this.appState,
    required this.onBack,
    required this.onForgotPassword,
    required this.onSignUp,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String? _emailError;
  String? _passwordError;
  String? _serverError;
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _emailError = null;
      _passwordError = null;
      _serverError = null;
    });

    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (email.isEmpty || !email.contains('@')) {
      setState(() => _emailError = 'Enter a valid email address');
      return;
    }
    if (password.isEmpty) {
      setState(() => _passwordError = 'Enter your password');
      return;
    }

    setState(() => _loading = true);
    try {
      final res = await widget.appState.api.post('/api/auth/login', {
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
                    Text('Log in', style: Date2Type.title()),
                    const SizedBox(height: Date2Spacing.s8),
                    Text('Good to see you again.', style: Date2Type.body(Date2Colors.muted)),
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
                      label: 'Email',
                      hint: 'you@example.com',
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      errorText: _emailError,
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    Date2TextField(
                      label: 'Password',
                      hint: 'Enter your password',
                      controller: _passwordCtrl,
                      obscureText: true,
                      errorText: _passwordError,
                    ),
                    const SizedBox(height: Date2Spacing.s12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: widget.onForgotPassword,
                        child: Text(
                          'Forgot password?',
                          style: Date2Type.small(Date2Colors.link).copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Date2Button(
                      label: 'Log in',
                      loading: _loading,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Center(
                      child: GestureDetector(
                        onTap: widget.onSignUp,
                        child: RichText(
                          text: TextSpan(
                            style: Date2Type.small(Date2Colors.muted),
                            children: [
                              const TextSpan(text: 'New to date²? '),
                              TextSpan(
                                text: 'Sign up',
                                style: Date2Type.small(Date2Colors.link).copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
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
