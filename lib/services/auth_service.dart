import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:bcrypt/bcrypt.dart';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  late SupabaseClient _supabase;

  void initialize() {
    _supabase = Supabase.instance.client;
  }

  SupabaseClient get supabase => _supabase;

  String _generateToken() {
    var random = Random.secure();
    var bytes = List<int>.generate(32, (i) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  // Register new user using simple tables (no Supabase Auth email needed)
  Future<Map<String, dynamic>> register(
    String username,
    String password,
  ) async {
    try {
      // Check username exists
      var existing = await _supabase
          .from('users')
          .select('id')
          .eq('username', username)
          .maybeSingle();
      if (existing != null) {
        return {'success': false, 'message': 'Username taken'};
      }

      // Hash password
      var salt = BCrypt.gensalt();
      var passwordHash = BCrypt.hashpw(password, salt);

      // Create user
      var userRow = await _supabase
          .from('users')
          .insert({'username': username, 'password_hash': passwordHash})
          .select('id, username')
          .single();
      final String userId = userRow['id'] as String;

      // Create empty profile
      await _supabase.from('profiles').insert({
        'id': userId,
        'full_name': null,
        'avatar_url': null,
      });

      // Create session token
      final token = _generateToken();
      final expiresAt = DateTime.now().add(const Duration(days: 30));
      await _supabase.from('sessions').insert({
        'token': token,
        'user_id': userId,
        'expires_at': expiresAt.toIso8601String(),
      });

      return {
        'success': true,
        'token': token,
        'user': {
          'id': userId,
          'username': username,
          'full_name': null,
          'bio': null,
          'avatar_url': null,
        },
      };
    } catch (e) {
      return {'success': false, 'message': 'Register failed: ${e.toString()}'};
    }
  }

  // Login user against users table
  Future<Map<String, dynamic>> login(String username, String password) async {
    try {
      var userRow = await _supabase
          .from('users')
          .select('id, username, password_hash')
          .eq('username', username)
          .maybeSingle();
      if (userRow == null) {
        return {'success': false, 'message': 'Wrong username or password'};
      }
      final String hash = userRow['password_hash'] as String;
      if (!BCrypt.checkpw(password, hash)) {
        return {'success': false, 'message': 'Wrong username or password'};
      }
      final String userId = userRow['id'] as String;

      // remove old sessions
      await _supabase.from('sessions').delete().eq('user_id', userId);
      // create new session
      final token = _generateToken();
      final expiresAt = DateTime.now().add(const Duration(days: 30));
      await _supabase.from('sessions').insert({
        'token': token,
        'user_id': userId,
        'expires_at': expiresAt.toIso8601String(),
      });

      final profile = await _supabase
          .from('profiles')
          .select('full_name, avatar_url')
          .eq('id', userId)
          .maybeSingle();

      return {
        'success': true,
        'token': token,
        'user': {
          'id': userId,
          'username': username,
          'full_name': profile?['full_name'],
          'avatar_url': profile?['avatar_url'],
        },
      };
    } catch (e) {
      return {'success': false, 'message': 'Login failed: ${e.toString()}'};
    }
  }

  // Verify session from our sessions table
  Future<Map<String, dynamic>?> verifySession(String token) async {
    try {
      final session = await _supabase
          .from('sessions')
          .select('user_id, expires_at')
          .eq('token', token)
          .maybeSingle();
      if (session == null) return null;
      final expiresAt = DateTime.tryParse(session['expires_at'] as String? ?? '');
      if (expiresAt == null || expiresAt.isBefore(DateTime.now())) {
        await _supabase.from('sessions').delete().eq('token', token);
        return null;
      }
      final String userId = session['user_id'] as String;
      final userRow = await _supabase
          .from('users')
          .select('id, username')
          .eq('id', userId)
          .single();
      final profile = await _supabase
          .from('profiles')
          .select('full_name, avatar_url')
          .eq('id', userId)
          .maybeSingle();
      return {
        'id': userRow['id'],
        'username': userRow['username'],
        'full_name': profile?['full_name'],
        'avatar_url': profile?['avatar_url'],
      };
    } catch (e) {
      return null;
    }
  }

  // Logout (remove session row)
  Future<void> logout(String token) async {
    try {
      await _supabase.from('sessions').delete().eq('token', token);
    } catch (e) {}
  }

  // Update profile simple
  Future<Map<String, dynamic>> updateProfile({
    required String userId,
    String? fullName,
    String? avatarUrl,
  }) async {
    try {
      var updateData = <String, dynamic>{};
      if (fullName != null) updateData['full_name'] = fullName;
      if (avatarUrl != null) updateData['avatar_url'] = avatarUrl;

      if (updateData.isEmpty) {
        return {'success': true};
      }

      await _supabase.from('profiles').update(updateData).eq('id', userId);

      return {
        'success': true,
        'full_name': fullName,
        'avatar_url': avatarUrl,
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Update profile failed: ${e.toString()}',
      };
    }
  }

  // Delete account: remove wishlists, sessions, profiles, users
  Future<bool> deleteAccount(String userId) async {
    try {
      try { await _supabase.from('wishlists').delete().eq('user_id', userId); } catch (_) {}
      try { await _supabase.from('sessions').delete().eq('user_id', userId); } catch (_) {}
      try { await _supabase.from('profiles').delete().eq('id', userId); } catch (_) {}
      await _supabase.from('users').delete().eq('id', userId);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Upload avatar bytes to Supabase Storage bucket 'profile_pic' and update profile.avatar_url
  Future<String?> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    String fileExtension = 'jpg',
  }) async {
    try {
      final ext = (fileExtension.isEmpty ? 'jpg' : fileExtension).toLowerCase();
      final contentType = switch (ext) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'gif' => 'image/gif',
        'webp' => 'image/webp',
        _ => 'application/octet-stream',
      };
      var path = '$userId/${DateTime.now().millisecondsSinceEpoch}.$ext';
      await _supabase.storage
          .from('profile_pic')
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              upsert: true,
              contentType: contentType,
            ),
          );
      var publicUrl = _supabase.storage.from('profile_pic').getPublicUrl(path);
      await _supabase
          .from('profiles')
          .update({'avatar_url': publicUrl})
          .eq('id', userId);
      return publicUrl;
    } catch (e) {
      return null;
    }
  }

}
