import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

class AuthService {
  static const String _userKey = 'utb_active_user';
  static UserModel? currentUser;
  static final ValueNotifier<int> profileNotifier = ValueNotifier<int>(0);

  static Future<UserModel?> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_userKey);
    if (userJson != null) {
      try {
        final map = jsonDecode(userJson) as Map<String, dynamic>;
        currentUser = UserModel.fromJson(map);
        return currentUser;
      } catch (e) {
        debugPrint('Error loading saved user: $e');
      }
    }
    return null;
  }

  static Future<UserModel?> login(String nim, String password) async {
    final client = Supabase.instance.client;
    final cleanNim = nim.trim();
    final cleanPassword = password.trim();

    final response = await client
        .from('user_profiles')
        .select()
        .eq('nim', cleanNim)
        .eq('password', cleanPassword)
        .maybeSingle();

    if (response == null) {
      return null;
    }

    final user = UserModel.fromJson(response);
    currentUser = user;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
    return user;
  }

  static Future<void> logout() async {
    currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
  }

  // Autentikasi dengan Akun Google via Supabase OAuth
  static Future<bool> loginWithGoogle() async {
    final client = Supabase.instance.client;
    try {
      final authResult = await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? null : 'io.supabase.ddevhub://login-callback',
      );

      final supaUser = client.auth.currentUser;
      if (supaUser != null) {
        final email = supaUser.email ?? '';
        final name = supaUser.userMetadata?['full_name'] as String? ??
            supaUser.userMetadata?['name'] as String? ??
            (email.isNotEmpty ? email.split('@').first : 'Mahasiswa Google');

        // Cek apakah akun profil sudah ada di user_profiles
        var existing = await client
            .from('user_profiles')
            .select()
            .or('nim.eq.$email,name.eq.$name')
            .maybeSingle();

        if (existing == null) {
          final newNim = email.contains('@') ? email.split('@').first : 'G-${supaUser.id.substring(0, 8)}';
          final newProfile = {
            'nim': newNim,
            'name': name,
            'password': supaUser.id,
            'class_name': 'TIF RP 24A CID',
            'role': (email.toLowerCase().contains('davin') || name.toLowerCase().contains('davin')) ? 'admin' : 'student',
            'is_connected': false,
          };
          await client.from('user_profiles').insert(newProfile);
          existing = newProfile;
        }

        final user = UserModel.fromJson(existing);
        currentUser = user;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_userKey, jsonEncode(user.toJson()));
        return true;
      }
      return authResult;
    } catch (e) {
      debugPrint('Google Sign-In exception: $e');
      return false;
    }
  }

  // Cek apakah mahasiswa sudah terdaftar berdasarkan NIM
  static Future<UserModel?> getUserByNim(String nim) async {
    final client = Supabase.instance.client;
    try {
      final response = await client
          .from('user_profiles')
          .select()
          .eq('nim', nim.trim())
          .maybeSingle();
      if (response == null) return null;
      return UserModel.fromJson(response);
    } catch (_) {
      return null;
    }
  }

  static Future<bool> createUser({
    required String nim,
    required String name,
    required String password,
    required String className,
    String role = 'student',
  }) async {
    final client = Supabase.instance.client;
    try {
      await client.from('user_profiles').insert({
        'nim': nim.trim(),
        'name': name.trim(),
        'password': password.trim(),
        'class_name': className.trim(),
        'role': role,
        'is_connected': false,
      });
      return true;
    } catch (e) {
      debugPrint('Error creating user: $e');
      return false;
    }
  }

  static Future<List<UserModel>> fetchUsers() async {
    final client = Supabase.instance.client;
    final response = await client.from('user_profiles').select().order('name');
    return (response as List).map((json) => UserModel.fromJson(json)).toList();
  }

  static Future<bool> updateUser({
    required String nim,
    required String name,
    required String className,
    String? password,
    required String role,
  }) async {
    final client = Supabase.instance.client;
    try {
      final payload = <String, dynamic>{
        'name': name.trim(),
        'class_name': className.trim(),
        'role': role,
      };
      if (password != null && password.trim().isNotEmpty) {
        payload['password'] = password.trim();
      }

      await client.from('user_profiles').update(payload).eq('nim', nim);

      // Jika yang diubah adalah akun admin/user yang sedang login, perbarui currentUser juga
      if (currentUser?.nim == nim) {
        currentUser = UserModel(
          nim: currentUser!.nim,
          name: name.trim(),
          role: role,
          className: className.trim(),
          utbCookie: currentUser!.utbCookie,
          isConnected: currentUser!.isConnected,
        );
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_userKey, jsonEncode(currentUser!.toJson()));
        profileNotifier.value++;
      }
      return true;
    } catch (e) {
      debugPrint('Error updating user: $e');
      return false;
    }
  }

  static Future<bool> updateProfile({
    required String name,
    required String className,
  }) async {
    final user = currentUser;
    if (user == null) return false;
    final client = Supabase.instance.client;
    try {
      final payload = <String, dynamic>{
        'name': name.trim(),
        'class_name': className.trim(),
      };
      await client.from('user_profiles').update(payload).eq('nim', user.nim);

      currentUser = UserModel(
        nim: user.nim,
        name: name.trim(),
        password: user.password,
        role: user.role,
        className: className.trim(),
        utbCookie: user.utbCookie,
        isConnected: user.isConnected,
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userKey, jsonEncode(currentUser!.toJson()));
      profileNotifier.value++;
      return true;
    } catch (e) {
      debugPrint('Error updating profile: $e');
      return false;
    }
  }

  static Future<bool> uploadAvatar(String nim, Uint8List imageBytes) async {
    final client = Supabase.instance.client;
    try {
      await client.storage.from('avatars').uploadBinary(
            '$nim.jpg',
            imageBytes,
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'image/jpeg',
            ),
          );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('avatar_ts_$nim', DateTime.now().millisecondsSinceEpoch);
      profileNotifier.value++;
      return true;
    } catch (e) {
      debugPrint('Error uploadAvatar: $e');
      return false;
    }
  }

  static Future<int?> getAvatarTimestamp(String nim) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt('avatar_ts_$nim');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> deleteAvatar(String nim) async {
    final client = Supabase.instance.client;
    try {
      await client.storage.from('avatars').remove(['$nim.jpg']);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('avatar_ts_$nim');
      profileNotifier.value++;
      return true;
    } catch (e) {
      debugPrint('Error deleteAvatar: $e');
      return false;
    }
  }

  static Future<bool> updatePassword(String nim, String newPassword) async {
    final client = Supabase.instance.client;
    try {
      await client.from('user_profiles').update({
        'password': newPassword.trim(),
      }).eq('nim', nim);
      return true;
    } catch (e) {
      debugPrint('Error updating password: $e');
      return false;
    }
  }

  static Future<bool> deleteUser(String nim) async {
    final client = Supabase.instance.client;
    try {
      await client.from('user_profiles').delete().eq('nim', nim);
      return true;
    } catch (e) {
      debugPrint('Error deleting user: $e');
      return false;
    }
  }

  static Future<void> updateCookie(String nim, String cookie) async {
    final client = Supabase.instance.client;
    await client.from('user_profiles').update({
      'utb_cookie': cookie,
      'is_connected': true,
    }).eq('nim', nim);

    if (currentUser?.nim == nim) {
      currentUser = UserModel(
        nim: currentUser!.nim,
        name: currentUser!.name,
        role: currentUser!.role,
        className: currentUser!.className,
        utbCookie: cookie,
        isConnected: true,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userKey, jsonEncode(currentUser!.toJson()));
    }
  }
}
