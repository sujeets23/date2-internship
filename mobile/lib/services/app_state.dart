import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/models.dart';
import 'api_client.dart';

class AppState extends ChangeNotifier {
  static const _tokenKey = 'date2_jwt';

  final ApiClient api = ApiClient();
  Date2User? currentUser;
  bool initialized = false;
  int unreadChats = 0;
  int unreadNotifications = 0;

  WebSocketChannel? _channel;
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
    notifyListeners();
  }

  void enterPreviewMode() {
    currentUser = const Date2User(
      id: 'preview-user',
      firstName: 'Alex',
      age: 28,
      city: 'Brooklyn, NY',
      pronouns: 'They/Them',
      promptQuestion: 'A perfect Sunday',
      promptAnswer: 'Coffee, a long walk, and nowhere to be.',
      interests: ['Film photos', 'Good coffee', 'Live music'],
      photos: [
        'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=800&q=80',
      ],
      onboardingComplete: true,
      emailVerified: false,
      kycStatus: 'unverified',
      email: 'alex@example.com',
      hasActiveSubscription: true,
    );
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
    _channel?.sink.close();
    if (api.token == null) return;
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
        onError: (_) {},
        onDone: () {},
      );
    } catch (_) {}
  }

  void sendWs(Map<String, dynamic> event) {
    try {
      _channel?.sink.add(jsonEncode(event));
    } catch (_) {}
  }

  Future<void> logout() async {
    _channel?.sink.close();
    _channel = null;
    api.token = null;
    currentUser = null;
    unreadChats = 0;
    unreadNotifications = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    notifyListeners();
  }

  @override
  void dispose() {
    _channel?.sink.close();
    _wsController.close();
    super.dispose();
  }
}
