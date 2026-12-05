import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;
  final String? reason;

  ApiException(this.message, this.statusCode, {this.reason});

  @override
  String toString() => message;
}

class ApiClient {
  String? token;

  String get baseUrl {
    if (kIsWeb) return 'http://localhost:3001';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3001';
    }
    return 'http://localhost:3001';
  }

  String get wsUrl {
    final httpBase = baseUrl;
    final wsBase = httpBase.replaceFirst('http://', 'ws://').replaceFirst('https://', 'wss://');
    return '$wsBase/ws?token=${Uri.encodeComponent(token ?? '')}';
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<Map<String, dynamic>> get(String path) async {
    final res = await http.get(Uri.parse('$baseUrl$path'), headers: _headers);
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) async {
    final res = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: _headers,
      body: jsonEncode(body ?? {}),
    );
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> put(String path, [Map<String, dynamic>? body]) async {
    final res = await http.put(
      Uri.parse('$baseUrl$path'),
      headers: _headers,
      body: jsonEncode(body ?? {}),
    );
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> delete(String path) async {
    final res = await http.delete(Uri.parse('$baseUrl$path'), headers: _headers);
    return _handleResponse(res);
  }

  Future<String> uploadPhoto(XFile file) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/profile/photos'));
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    final bytes = await file.readAsBytes();
    req.files.add(http.MultipartFile.fromBytes('photo', bytes, filename: file.name));
    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    final data = _handleResponse(res);
    return data['url'] as String;
  }

  Future<Map<String, dynamic>> uploadVoiceMessage({
    required String matchId,
    required XFile audioFile,
    required int durationSeconds,
  }) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/chats/$matchId/voice'));
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    req.fields['durationSeconds'] = '$durationSeconds';
    final bytes = await audioFile.readAsBytes();
    req.files.add(http.MultipartFile.fromBytes(
      'audio',
      bytes,
      filename: audioFile.name.isNotEmpty ? audioFile.name : 'voice.m4a',
    ));
    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> submitKyc({
    required String issuingCountry,
    required String idType,
    required String idNumber,
    required XFile idDocument,
    XFile? idBack,
    required XFile selfie,
  }) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/profile/verification/submit'));
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    req.fields['issuingCountry'] = issuingCountry;
    req.fields['idType'] = idType;
    req.fields['idNumber'] = idNumber;
    req.files.add(http.MultipartFile.fromBytes(
      'idDocument',
      await idDocument.readAsBytes(),
      filename: idDocument.name,
    ));
    if (idBack != null) {
      req.files.add(http.MultipartFile.fromBytes(
        'idBack',
        await idBack.readAsBytes(),
        filename: idBack.name,
      ));
    }
    req.files.add(http.MultipartFile.fromBytes(
      'selfie',
      await selfie.readAsBytes(),
      filename: selfie.name,
    ));
    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    return _handleResponse(res);
  }

  Map<String, dynamic> _handleResponse(http.Response res) {
    Map<String, dynamic> decoded = {};
    if (res.body.isNotEmpty) {
      decoded = jsonDecode(res.body) as Map<String, dynamic>;
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return decoded;
    }
    throw ApiException(
      (decoded['error'] ?? 'Request failed (${res.statusCode})') as String,
      res.statusCode,
      reason: decoded['reason'] as String?,
    );
  }
}
