import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/models.dart';
import 'api_client.dart';

class AppState extends ChangeNotifier {
  static const _tokenKey = 'date2_jwt';
  static const _demoProfileKey = 'date2_demo_profile';

  final ApiClient api = ApiClient();
  Date2User? currentUser;
  bool initialized = false;
  int unreadChats = 0;
  int unreadNotifications = 0;

  WebSocketChannel? _channel;
  Timer? _reconnectTimer;
  bool _disposed = false;
  final _wsController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get wsEvents => _wsController.stream;

  Future<void> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString(_tokenKey);
      if (savedToken != null && savedToken.isNotEmpty) {
        api.token = savedToken;
        final res = await api.get('/api/auth/me');
        currentUser = Date2User.fromJson(res['user'] as Map<String, dynamic>);
        unreadNotifications = (res['unreadNotifications'] ?? 0) as int;
        _connectWs();
        await refreshChatCounts();
      } else {
        final demoJson = prefs.getString(_demoProfileKey);
        if (demoJson != null && demoJson.isNotEmpty) {
          currentUser = Date2User.fromJson(jsonDecode(demoJson) as Map<String, dynamic>);
        }
      }
    } catch (_) {
      api.token = null;
      currentUser = null;
    } finally {
      initialized = true;
      notifyListeners();
    }
  }

  Future<void> setSession(String token, Date2User user) async {
    api.token = token;
    currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    _connectWs();
    await refreshChatCounts();
    notifyListeners();
  }

  void updateUser(Date2User user) {
    currentUser = user;
    if (user.id == 'preview-user') {
      _persistDemoUser(user);
    }
    notifyListeners();
  }

  Future<void> _persistDemoUser(Date2User user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _demoProfileKey,
        jsonEncode({
          'id': user.id,
          'username': user.username,
          'firstName': user.firstName,
          'age': user.age,
          'city': user.city,
          'pronouns': user.pronouns,
          'bio': user.bio,
          'genderIdentity': user.genderIdentity,
          'sex': user.sex,
          'discoveryPreferences': user.discoveryPreferences,
          'orientation': user.orientation,
          'showOrientation': user.showOrientation,
          'lookingFor': user.lookingFor,
          'promptQuestion': user.promptQuestion,
          'promptAnswer': user.promptAnswer,
          'interests': user.interests,
          'photos': user.photos,
          'kycStatus': user.kycStatus,
          'email': user.email,
          'dateOfBirth': user.dateOfBirth,
          'onboardingStep': user.onboardingStep,
          'onboardingComplete': user.onboardingComplete,
          'hasActiveSubscription': user.hasActiveSubscription,
        }),
      );
    } catch (_) {}
  }

  Future<void> enterPreviewMode() async {
    final prefs = await SharedPreferences.getInstance();
    final savedDemo = prefs.getString(_demoProfileKey);
    if (savedDemo != null && savedDemo.isNotEmpty) {
      currentUser = Date2User.fromJson(jsonDecode(savedDemo) as Map<String, dynamic>);
      notifyListeners();
      return;
    }
    const demo = Date2User(
      id: 'preview-user',
      username: 'alex',
      firstName: 'Alex',
      age: 28,
      city: 'Brooklyn, NY',
      pronouns: 'They/Them',
      bio: 'Film camera in my tote bag, hunting for the best espresso in Brooklyn.',
      promptQuestion: 'A perfect Sunday',
      promptAnswer: 'Coffee, a long walk, and nowhere to be.',
      interests: ['Film photos', 'Good coffee', 'Live music'],
      photos: [
        'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=800&q=80',
        'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=800&q=80',
      ],
      onboardingComplete: true,
      emailVerified: false,
      kycStatus: 'unverified',
      email: 'alex@example.com',
      hasActiveSubscription: true,
    );
    currentUser = demo;
    await _persistDemoUser(demo);
    notifyListeners();
  }

  Future<void> refreshUser() async {
    if (api.token == null) return;
    final res = await api.get('/api/auth/me');
    currentUser = Date2User.fromJson(res['user'] as Map<String, dynamic>);
    unreadNotifications = (res['unreadNotifications'] ?? 0) as int;
    notifyListeners();
  }

  Future<void> refreshChatCounts() async {
    if (api.token == null || currentUser == null || !currentUser!.onboardingComplete) return;
    try {
      final res = await api.get('/api/chats');
      unreadChats = (res['totalUnread'] ?? 0) as int;
      notifyListeners();
    } catch (_) {}
  }

  void _connectWs() {
    _reconnectTimer?.cancel();
    _channel?.sink.close();
    if (api.token == null || _disposed) return;
    try {
      _channel = WebSocketChannel.connect(Uri.parse(api.wsUrl));
      _channel!.stream.listen(
        (data) {
          try {
            final map = jsonDecode(data.toString()) as Map<String, dynamic>;
            _wsController.add(map);
            final type = map['type'] as String?;
            if (type == 'message:new' || type == 'match:new') {
              refreshChatCounts();
            }
            if (type == 'notification:new') {
              unreadNotifications++;
              notifyListeners();
            }
          } catch (_) {}
        },
        onError: (_) => _scheduleReconnect(),
        onDone: () => _scheduleReconnect(),
      );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_disposed || api.token == null) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 3), () {
      if (!_disposed && api.token != null) {
        _connectWs();
      }
    });
  }

  void sendWs(Map<String, dynamic> event) {
    try {
      _channel?.sink.add(jsonEncode(event));
    } catch (_) {}
  }

  Future<void> logout() async {
    _reconnectTimer?.cancel();
    _channel?.sink.close();
    _channel = null;
    api.token = null;
    currentUser = null;
    unreadChats = 0;
    unreadNotifications = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_demoProfileKey);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _channel?.sink.close();
    _wsController.close();
    super.dispose();
  }
}
