import 'dart:async';
import 'package:flutter/material.dart';
import 'models/models.dart';
import 'screens/auth/email_otp_screen.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/auth/verification_screen.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/chat/chat_list_screen.dart';
import 'screens/chat/chat_thread_screen.dart';
import 'screens/chat/video_call_screen.dart';
import 'screens/discovery/explore_screen.dart';
import 'screens/discovery/home_screen.dart';
import 'screens/onboarding/onboarding_flow.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/subscription/subscription_screen.dart';
import 'services/app_state.dart';
import 'theme/date2_theme.dart';
import 'widgets/date2_components.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Date2App());
}

class Date2App extends StatefulWidget {
  const Date2App({super.key});

  @override
  State<Date2App> createState() => _Date2AppState();
}

class _Date2AppState extends State<Date2App> {
  final AppState _appState = AppState();
  bool _skippedOnboarding = false;
  bool _skippedPaywall = false;

  @override
  void initState() {
    super.initState();
    _appState.restoreSession();
  }

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Date²',
      debugShowCheckedModeBanner: false,
      theme: buildDate2Theme(),
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth > 520) {
              return Container(
                color: Date2Colors.surface,
                alignment: Alignment.center,
                child: Container(
                  width: 412,
                  height: constraints.maxHeight.clamp(680.0, 892.0),
                  decoration: BoxDecoration(
                    color: Date2Colors.canvas,
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(color: Date2Colors.border),
                    boxShadow: [
                      BoxShadow(
                        color: Date2Colors.ink.withValues(alpha: 0.08),
                        blurRadius: 32,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: child,
                ),
              );
            }
            return child ?? const SizedBox.shrink();
          },
        );
      },
      home: ListenableBuilder(
        listenable: _appState,
        builder: (context, _) {
          if (!_appState.initialized) {
            return const Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Date2Logo(size: 32),
                    SizedBox(height: 16),
                    CircularProgressIndicator(color: Date2Colors.ink, strokeWidth: 2),
                  ],
                ),
              ),
            );
          }

          final user = _appState.currentUser;
          if (user == null) {
            return _AuthGate(appState: _appState);
          }

          if (!user.onboardingComplete && !_skippedOnboarding) {
            return _OnboardingGate(
              appState: _appState,
              onSkip: () => setState(() => _skippedOnboarding = true),
            );
          }

          if (!user.hasActiveSubscription && !_skippedPaywall) {
            return SubscriptionScreen(
              appState: _appState,
              isPaywall: true,
              onSkip: () => setState(() => _skippedPaywall = true),
            );
          }

          return _MainShell(appState: _appState);
        },
      ),
    );
  }
}

enum _AuthView { welcome, login, signup, forgot }

class _AuthGate extends StatefulWidget {
  final AppState appState;
  const _AuthGate({required this.appState});

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  _AuthView _view = _AuthView.welcome;

  @override
  Widget build(BuildContext context) {
    switch (_view) {
      case _AuthView.welcome:
        return WelcomeScreen(
          onGetStarted: () => setState(() => _view = _AuthView.signup),
          onLogin: () => setState(() => _view = _AuthView.login),
          onSkip: () => widget.appState.enterPreviewMode(),
        );
      case _AuthView.login:
        return LoginScreen(
          appState: widget.appState,
          onBack: () => setState(() => _view = _AuthView.welcome),
          onForgotPassword: () => setState(() => _view = _AuthView.forgot),
          onSignUp: () => setState(() => _view = _AuthView.signup),
        );
      case _AuthView.signup:
        return SignUpScreen(
          appState: widget.appState,
          onBack: () => setState(() => _view = _AuthView.welcome),
          onLogin: () => setState(() => _view = _AuthView.login),
        );
      case _AuthView.forgot:
        return ForgotPasswordScreen(
          appState: widget.appState,
          onBackToLogin: () => setState(() => _view = _AuthView.login),
        );
    }
  }
}

class _OnboardingGate extends StatefulWidget {
  final AppState appState;
  final VoidCallback? onSkip;
  const _OnboardingGate({required this.appState, this.onSkip});

  @override
  State<_OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<_OnboardingGate> {
  bool _passedEmailStep = false;
  bool _passedVerificationStep = false;

  @override
  Widget build(BuildContext context) {
    final user = widget.appState.currentUser!;
    if (!user.emailVerified && !_passedEmailStep) {
      return EmailOtpScreen(
        appState: widget.appState,
        onContinue: () => setState(() => _passedEmailStep = true),
      );
    }
    if (user.kycStatus == 'unverified' && !_passedVerificationStep) {
      return VerificationScreen(
        appState: widget.appState,
        onDone: () => setState(() => _passedVerificationStep = true),
      );
    }
    return OnboardingFlow(
      appState: widget.appState,
      onSkip: widget.onSkip,
    );
  }
}

class _MainShell extends StatefulWidget {
  final AppState appState;
  const _MainShell({required this.appState});

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  int _tabIndex = 0;
  StreamSubscription<Map<String, dynamic>>? _wsSub;

  @override
  void initState() {
    super.initState();
    _wsSub = widget.appState.wsEvents.listen((event) {
      if (event['type'] == 'call:incoming' && mounted) {
        final callId = event['callId'] as String;
        final matchId = event['matchId'] as String? ?? '';
        final callerId = event['callerId'] as String? ?? '';
        final callerName = event['callerName'] as String? ?? 'Your match';
        final callerPhoto = event['callerPhoto'] as String? ?? '';

        Navigator.of(context).push(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => VideoCallScreen(
              appState: widget.appState,
              matchId: matchId,
              isCaller: false,
              incomingCallId: callId,
              otherUser: Date2User(
                id: callerId,
                firstName: callerName,
                city: '',
                photos: callerPhoto.isNotEmpty ? [callerPhoto] : const [],
              ),
            ),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    super.dispose();
  }

  void _openChatThread(String matchId, Date2User user) {
    setState(() => _tabIndex = 2);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatThreadScreen(
          appState: widget.appState,
          matchId: matchId,
          otherUser: user,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: [
          HomeScreen(appState: widget.appState, onOpenChat: _openChatThread),
          ExploreScreen(appState: widget.appState, onOpenChat: _openChatThread),
          ChatListScreen(appState: widget.appState),
          ProfileScreen(appState: widget.appState),
        ],
      ),
      bottomNavigationBar: Date2BottomNav(
        currentIndex: _tabIndex,
        unreadChats: widget.appState.unreadChats,
        onTap: (i) => setState(() => _tabIndex = i),
      ),
    );
  }
}
