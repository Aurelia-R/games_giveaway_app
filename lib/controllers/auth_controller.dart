import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import 'dart:typed_data';

class User {
  final String id;
  final String username;
  final String? fullName;
  final String? avatar_url;
  final DateTime? createdAt;

  User({
    required this.id,
    required this.username,
    this.fullName,
    this.avatar_url,
    this.createdAt,
  });

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as String,
      username: map['username'] as String,
      fullName: map['full_name'] as String?,
      avatar_url: map['avatar_url'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : null,
    );
  }
}

class AuthController extends ChangeNotifier {
  final _authService = AuthService();
  User? _user;
  String? _token;
  var _loading = false;

  User? get currentUser => _user;
  String? get sessionToken => _token;
  bool get isLoading => _loading;
  bool get isAuthenticated => _user != null;

  Future<void> initialize() async {
    _loading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('session_token');
      final userData = await _authService.verifySession(token ?? '');
      if (userData != null) {
        _user = User.fromMap(userData);
        _token = token;
      } else {
        await prefs.remove('session_token');
        await prefs.remove('session_refresh_token');
      }
    } catch (e) {
      // Ignore error
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> register(String username, String password) async {
    _loading = true;
    notifyListeners();
    try {
      var result = await _authService.register(username, password);
      return await _handleResult(result);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String username, String password) async {
    _loading = true;
    notifyListeners();
    try {
      var result = await _authService.login(username, password);
      return await _handleResult(result);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      if (_token != null) {
        await _authService.logout(_token!);
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('session_token');

      _user = null;
      _token = null;
      notifyListeners();
    } catch (e) {
      // Ignore error, still logout
      _user = null;
      _token = null;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    String? fullName,
    String? avatarUrl,
  }) async {
    if (_user == null) return false;
    try {
      final result = await _authService.updateProfile(
        userId: _user!.id,
        fullName: fullName,
        avatarUrl: avatarUrl,
      );
      if (result['success'] == true) {
        _user = User(
          id: _user!.id,
          username: _user!.username,
          fullName: fullName ?? _user!.fullName,
          avatar_url: avatarUrl ?? _user!.avatar_url,
          createdAt: _user!.createdAt,
        );
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteAccount() async {
    if (_user == null) return false;
    try {
      final ok = await _authService.deleteAccount(_user!.id);
      if (ok) {
        await _clearSession();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<String?> uploadAvatarBytes(Uint8List bytes, String ext) async {
    if (_user == null) return null;
    final url = await _authService.uploadAvatar(
      userId: _user!.id,
      bytes: bytes,
      fileExtension: ext,
    );
    if (url != null) {
      await updateProfile(avatarUrl: url);
    }
    return url;
  }

  // Simple helpers
  Future<void> _saveSession(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('session_token', token);
    _token = token;
  }

  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('session_token');
    _user = null;
    _token = null;
    notifyListeners();
  }

  User _userFrom(Map<String, dynamic> userData) {
    return User(
      id: userData['id'] as String,
      username: userData['username'] as String,
      fullName: userData['full_name'] as String?,
      avatar_url: userData['avatar_url'] as String?,
    );
  }

  Future<bool> _handleResult(Map<String, dynamic> result) async {
    if (result['success'] == true) {
      final token = result['token'] as String?;
      final refresh = result['refresh_token'] as String?;
      final userData = result['user'] as Map<String, dynamic>;
      if (token != null) {
        await _saveSession(token);
      }
      if (refresh != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('session_refresh_token', refresh);
      }
      _user = _userFrom(userData);
      notifyListeners();
      return true;
    } else {
      throw Exception(result['message'] ?? 'Auth failed');
    }
  }
}
