import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class EmailOtpScreen extends StatefulWidget {
  final AppState appState;
  final VoidCallback? onContinue;

  const EmailOtpScreen({
    super.key,
    required this.appState,
    this.onContinue,
  });

  @override
  State<EmailOtpScreen> createState() => _EmailOtpScreenState();
}

class _EmailOtpScreenState extends State<EmailOtpScreen> {
  final _codeCtrl = TextEditingController();
  bool _loading = false;
  bool _resending = false;
  bool _confirmed = false;
  bool _freshSent = false;
  String? _error;
  int _resendCooldown = 0;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _resendCooldown = 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendCooldown <= 1) {
        t.cancel();
        setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown--);
      }
    });
  }

  Future<void> _verify() async {
    final cleaned = _codeCtrl.text.replaceAll(RegExp(r'\s+'), '');
    setState(() {
      _error = null;
      _freshSent = false;
      _loading = true;
    });
    try {
      final res = await widget.appState.api.post('/api/auth/verify-otp', {
        'code': cleaned,
      });
      final user = Date2User.fromJson(res['user'] as Map<String, dynamic>);
      widget.appState.updateUser(user);
      if (mounted) setState(() => _confirmed = true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Unable to verify code. Check your connection.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    if (_resendCooldown > 0) return;
    setState(() {
      _error = null;
      _resending = true;
    });
    try {
      await widget.appState.api.post('/api/auth/send-otp');
      _codeCtrl.clear();
      setState(() => _freshSent = true);
      _startCooldown();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.appState.currentUser?.email ?? 'alex@example.com';

    if (_confirmed) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Date2TopBar(),
                const SizedBox(height: Date2Spacing.s32),
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Date2Colors.action,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded, size: 30, color: Date2Colors.ink),
                ),
                const SizedBox(height: Date2Spacing.s16),
                Text('EMAIL VERIFIED', style: Date2Type.eyebrow()),
                const SizedBox(height: Date2Spacing.s8),
                Text('Email confirmed', style: Date2Type.title()),
                const SizedBox(height: Date2Spacing.s8),
                Text(
                  'You’re ready to move on to identity verification.',
                  style: Date2Type.body(Date2Colors.muted),
                ),
                const Spacer(),
                Date2Button(
                  label: 'Continue',
                  onPressed: widget.onContinue ?? () => Navigator.pop(context),
                ),
                const SizedBox(height: Date2Spacing.s24),
              ],
            ),
          ),
        ),
      );
    }

    final title = _error != null
        ? 'Try that code again'
        : _freshSent
            ? 'New code sent'
            : 'Verify your email';

    final subtitle = _error != null
        ? 'Check you’re using the latest email from date².'
        : _freshSent
            ? 'We sent a fresh 6-digit code to $email.'
            : 'Enter the 6-digit code we sent to $email.';

    final digitsCount = _codeCtrl.text.replaceAll(RegExp(r'\s+'), '').length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Date2TopBar(
              leading: Navigator.canPop(context)
                  ? Date2IconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.pop(context),
                    )
                  : null,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: Date2Spacing.s16),
                    Text('ACCOUNT SECURITY', style: Date2Type.eyebrow()),
                    const SizedBox(height: Date2Spacing.s8),
                    Text(title, style: Date2Type.title()),
                    const SizedBox(height: Date2Spacing.s8),
                    Text(subtitle, style: Date2Type.body(Date2Colors.muted)),
                    const SizedBox(height: Date2Spacing.s24),
                    Date2TextField(
                      label: 'Verification code',
                      hint: '6-digit code',
                      controller: _codeCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 7,
                      errorText: _error != null ? ' ' : null,
                      helperText: _error == null && !_freshSent ? 'The code expires in 10 minutes.' : null,
                      onChanged: (_) => setState(() {}),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: Date2Spacing.s8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(Date2Spacing.s16),
                        decoration: BoxDecoration(
                          color: Date2Colors.dangerSoft,
                          borderRadius: BorderRadius.circular(Date2Radius.r16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Code not accepted', style: Date2Type.label(Date2Colors.danger)),
                            const SizedBox(height: 4),
                            Text(_error!, style: Date2Type.small(Date2Colors.danger)),
                          ],
                        ),
                      ),
                    ] else if (_freshSent) ...[
                      const SizedBox(height: Date2Spacing.s8),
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
                            Text('Use the latest email', style: Date2Type.label()),
                            const SizedBox(height: 4),
                            Text(
                              'If it hasn’t arrived, check your spam or junk folder.',
                              style: Date2Type.small(Date2Colors.muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: Date2Spacing.s24),
                    Date2Button(
                      label: 'Verify email',
                      loading: _loading,
                      onPressed: digitsCount >= 6 ? _verify : null,
                    ),
                    const SizedBox(height: Date2Spacing.s12),
                    Date2Button(
                      label: _resendCooldown > 0
                          ? 'Resend code in ${_resendCooldown}s'
                          : 'Resend code',
                      variant: Date2ButtonVariant.secondary,
                      loading: _resending,
                      onPressed: _resendCooldown > 0 ? null : _resend,
                    ),
                    if (widget.onContinue != null) ...[
                      const SizedBox(height: Date2Spacing.s12),
                      Date2Button(
                        label: 'Skip for now',
                        variant: Date2ButtonVariant.secondary,
                        onPressed: widget.onContinue,
                      ),
                    ],
                    const SizedBox(height: Date2Spacing.s24),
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
