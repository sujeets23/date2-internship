import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final AppState appState;
  final VoidCallback onBackToLogin;

  const ForgotPasswordScreen({
    super.key,
    required this.appState,
    required this.onBackToLogin,
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  bool _sentStep = false;
  bool _loading = false;
  String? _statusMessage;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendResetLink() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Enter a valid email address');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _statusMessage = null;
    });

    try {
      final res = await widget.appState.api.post('/api/auth/forgot-password', {'email': email});
      final delivery = res['emailDelivery'] as Map<String, dynamic>?;
      setState(() {
        _sentStep = true;
        if (delivery != null && delivery['delivered'] == false) {
          _statusMessage =
              'Reset code generated, but SMTP email delivery is not configured on the server (${delivery['reason']}).';
        }
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Unable to connect to Date² server.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _completeReset() async {
    if (_newPassCtrl.text != _confirmPassCtrl.text) {
      setState(() => _error = 'Passwords do not match');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.appState.api.post('/api/auth/reset-password', {
        'email': _emailCtrl.text.trim(),
        'code': _codeCtrl.text.trim(),
        'newPassword': _newPassCtrl.text,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated. You can now log in.')),
      );
      widget.onBackToLogin();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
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
                onTap: () {
                  if (_sentStep) {
                    setState(() => _sentStep = false);
                  } else {
                    widget.onBackToLogin();
                  }
                },
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
                child: _sentStep ? _buildCheckEmailView() : _buildRequestView(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: Date2Spacing.s16),
        Text('ACCOUNT RECOVERY', style: Date2Type.eyebrow()),
        const SizedBox(height: Date2Spacing.s8),
        Text('Reset password', style: Date2Type.title()),
        const SizedBox(height: Date2Spacing.s8),
        Text(
          'Enter the email you used to sign up. We’ll send you a code to choose a new password.',
          style: Date2Type.body(Date2Colors.muted),
        ),
        const SizedBox(height: Date2Spacing.s24),
        if (_error != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(Date2Spacing.s12),
            decoration: BoxDecoration(
              color: Date2Colors.dangerSoft,
              borderRadius: BorderRadius.circular(Date2Radius.r12),
            ),
            child: Text(_error!, style: Date2Type.small(Date2Colors.danger)),
          ),
          const SizedBox(height: Date2Spacing.s16),
        ],
        Date2TextField(
          label: 'Email',
          hint: 'alex@example.com',
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: Date2Spacing.s16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(Date2Spacing.s16),
          decoration: BoxDecoration(
            color: Date2Colors.limeSoft,
            borderRadius: BorderRadius.circular(Date2Radius.r16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Didn’t ask for a reset?', style: Date2Type.label()),
              const SizedBox(height: 4),
              Text(
                'Nothing changes unless you enter the code and set a new password.',
                style: Date2Type.small(Date2Colors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: Date2Spacing.s24),
        Date2Button(
          label: 'Send reset link',
          loading: _loading,
          onPressed: _sendResetLink,
        ),
        const SizedBox(height: Date2Spacing.s12),
        Date2Button(
          label: 'Back to login',
          variant: Date2ButtonVariant.secondary,
          onPressed: widget.onBackToLogin,
        ),
      ],
    );
  }

  Widget _buildCheckEmailView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: Date2Spacing.s16),
        Text('ACCOUNT RECOVERY', style: Date2Type.eyebrow()),
        const SizedBox(height: Date2Spacing.s8),
        Text('Check your email', style: Date2Type.title()),
        const SizedBox(height: Date2Spacing.s8),
        Text(
          'If there’s an account for ${_emailCtrl.text.trim()}, you’ll receive a 6-digit code to reset your password.',
          style: Date2Type.body(Date2Colors.muted),
        ),
        const SizedBox(height: Date2Spacing.s24),
        if (_statusMessage != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(Date2Spacing.s12),
            decoration: BoxDecoration(
              color: Date2Colors.dangerSoft,
              borderRadius: BorderRadius.circular(Date2Radius.r12),
            ),
            child: Text(_statusMessage!, style: Date2Type.small(Date2Colors.danger)),
          ),
          const SizedBox(height: Date2Spacing.s16),
        ],
        if (_error != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(Date2Spacing.s12),
            decoration: BoxDecoration(
              color: Date2Colors.dangerSoft,
              borderRadius: BorderRadius.circular(Date2Radius.r12),
            ),
            child: Text(_error!, style: Date2Type.small(Date2Colors.danger)),
          ),
          const SizedBox(height: Date2Spacing.s16),
        ],
        Date2TextField(
          label: '6-digit reset code',
          hint: '123456',
          controller: _codeCtrl,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: Date2Spacing.s16),
        Date2TextField(
          label: 'New password',
          hint: 'At least 8 characters',
          controller: _newPassCtrl,
          obscureText: true,
        ),
        const SizedBox(height: Date2Spacing.s16),
        Date2TextField(
          label: 'Confirm password',
          hint: 'Re-enter your new password',
          controller: _confirmPassCtrl,
          obscureText: true,
        ),
        const SizedBox(height: Date2Spacing.s16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(Date2Spacing.s16),
          decoration: BoxDecoration(
            color: Date2Colors.surface,
            borderRadius: BorderRadius.circular(Date2Radius.r16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Can’t find it?', style: Date2Type.label()),
              const SizedBox(height: 4),
              Text(
                'Give it a minute, then check your spam or junk folder. You can also try a different email address.',
                style: Date2Type.small(Date2Colors.muted),
              ),
              const SizedBox(height: Date2Spacing.s12),
              GestureDetector(
                onTap: () => setState(() => _sentStep = false),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Use a different email', style: Date2Type.label()),
                    const Icon(Icons.chevron_right_rounded, color: Date2Colors.muted),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Date2Spacing.s24),
        Date2Button(
          label: 'Update password',
          loading: _loading,
          onPressed: _completeReset,
        ),
        const SizedBox(height: Date2Spacing.s12),
        Date2Button(
          label: 'Back to login',
          variant: Date2ButtonVariant.secondary,
          onPressed: widget.onBackToLogin,
        ),
        const SizedBox(height: Date2Spacing.s12),
        Date2Button(
          label: 'Resend email',
          variant: Date2ButtonVariant.secondary,
          onPressed: _sendResetLink,
        ),
        const SizedBox(height: Date2Spacing.s24),
      ],
    );
  }
}
