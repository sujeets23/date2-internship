import 'package:flutter/material.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class WelcomeScreen extends StatelessWidget {
  final VoidCallback onGetStarted;
  final VoidCallback onLogin;
  final VoidCallback? onSkip;

  const WelcomeScreen({
    super.key,
    required this.onGetStarted,
    required this.onLogin,
    this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full-bleed lifestyle background photo matching the PDF
          Image.network(
            'https://images.unsplash.com/photo-1516589178581-6cd7833ae3b2?auto=format&fit=crop&w=1000&q=85',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: Date2Colors.surface),
          ),
          // Soft top & bottom gradient scrims for legibility without altering brand look
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Date2Colors.canvas.withValues(alpha: 0.92),
                  Date2Colors.canvas.withValues(alpha: 0.15),
                  Date2Colors.action.withValues(alpha: 0.35),
                  Date2Colors.canvas.withValues(alpha: 0.96),
                ],
                stops: const [0.0, 0.28, 0.65, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Date2Spacing.s24,
                vertical: Date2Spacing.s16,
              ),
              child: Column(
                children: [
                  const SizedBox(height: Date2Spacing.s12),
                  const Date2Logo(size: 30),
                  const Spacer(flex: 3),
                  // "Talk to [real] souls! 💌🫶"
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Text('Talk to', style: Date2Type.display()),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        decoration: BoxDecoration(
                          color: Date2Colors.pinkAccent.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(Date2Radius.r16),
                        ),
                        child: Text(
                          'real',
                          style: Date2Type.display(Date2Colors.ink).copyWith(fontSize: 42),
                        ),
                      ),
                      Text('souls!', style: Date2Type.display()),
                      const Text('💌🫶', style: TextStyle(fontSize: 34)),
                    ],
                  ),
                  const Spacer(flex: 2),
                  Date2Button(
                    label: 'Get started',
                    onPressed: onGetStarted,
                  ),
                  const SizedBox(height: Date2Spacing.s16),
                  GestureDetector(
                    onTap: onLogin,
                    child: RichText(
                      text: TextSpan(
                        style: Date2Type.small(Date2Colors.ink),
                        children: [
                          const TextSpan(text: 'Already a user? '),
                          TextSpan(
                            text: 'Log in',
                            style: Date2Type.small(Date2Colors.link).copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (onSkip != null) ...[
                    const SizedBox(height: Date2Spacing.s8),
                    TextButton(
                      onPressed: onSkip,
                      child: Text(
                        'Skip for now',
                        style: Date2Type.small(Date2Colors.muted).copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: Date2Spacing.s12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
