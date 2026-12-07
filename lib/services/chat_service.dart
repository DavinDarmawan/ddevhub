import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/message_model.dart';
import 'auth_service.dart';
import 'notification_service.dart';

class ChatService {
  static SupabaseClient get client => Supabase.instance.client;

  // Ruangan chat yang sedang aktif dilihat user (agar tidak muncul notifikasi saat sedang buka ruangan tsb)
  static String? activeRoomId;
  static StreamSubscription<List<MessageModel>>? _chatNotifSubscription;
  static int _highestSeenMessageId = 0;

  // Mulai dengarkan pesan obrolan masuk untuk notifikasi otomatis HP
  static void startChatNotificationListener() {
    _chatNotifSubscription?.cancel();
    final currentUser = AuthService.currentUser;
    if (currentUser == null) return;

    _chatNotifSubscription = streamAllRecentMessages().listen((messages) {
      if (messages.isEmpty) return;

      // Saat pertama kali jalan, simpan ID tertinggi agar tidak spam pesan lama
      if (_highestSeenMessageId == 0) {
        for (final m in messages) {
          if (m.id > _highestSeenMessageId) {
            _highestSeenMessageId = m.id;
          }
        }
        return;
      }

      // Periksa pesan baru yang ID-nya lebih besar dari yang pernah dilihat
      for (final msg in messages) {
        if (msg.id > _highestSeenMessageId) {
          _highestSeenMessageId = msg.id;

          // Jangan notifikasi jika pesan dikirim oleh diri sendiri
          if (msg.senderNim.trim() == currentUser.nim.trim()) continue;

          // Jangan notifikasi jika user sedang membuka ruangan chat ini
          if (activeRoomId == msg.roomId) continue;

          // Jika Direct Message (DM), pastikan ditujukan untuk user ini
          if (msg.roomId.startsWith('dm_')) {
            if (!msg.roomId.contains(currentUser.nim.trim())) {
              continue;
            }
          }

          String? roomTitle;
          if (msg.roomId == 'community') {
            roomTitle = 'Komunitas';
          }

          // Munculkan notifikasi pop-up HP
          NotificationService.showChatNotification(
            id: msg.id,
            senderName: msg.senderName,
            message: msg.message,
            roomTitle: roomTitle,
          );
        }
      }
    });
  }

  static void stopChatNotificationListener() {
    _chatNotifSubscription?.cancel();
    _chatNotifSubscription = null;
  }

  // Generate deterministic room ID for 1-on-1 Direct Message
  static String getDmRoomId(String nimA, String nimB) {
    final list = [nimA.trim(), nimB.trim()]..sort();
    return 'dm_${list[0]}_${list[1]}';
  }

  // Stream 50 latest messages in real-time for a specific room
  static Stream<List<MessageModel>> streamMessages(String roomId) {
    return client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at', ascending: false)
        .limit(50)
        .map((data) {
          final list = data.map((json) => MessageModel.fromJson(json)).toList();
          return list.reversed.toList();
        });
  }

  // Stream all recent messages across rooms (untuk update preview pesan terakhir & urutan chat terbaru)
  static Stream<List<MessageModel>> streamAllRecentMessages() {
    return client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .limit(100)
        .map((data) => data.map((json) => MessageModel.fromJson(json)).toList());
  }

  // Local read tracking using SharedPreferences
  static String _readKey(String userNim, String roomId) => 'chat_last_read_${userNim.trim()}_$roomId';

  static Future<int> getLastReadMessageId(String userNim, String roomId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_readKey(userNim, roomId)) ?? 0;
  }

  static Future<void> markRoomAsRead(String userNim, String roomId, int latestMessageId) async {
    if (latestMessageId <= 0 || userNim.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_readKey(userNim, roomId)) ?? 0;
    if (latestMessageId > current) {
      await prefs.setInt(_readKey(userNim, roomId), latestMessageId);
    }
  }

  static Future<Map<String, int>> getAllLastReadMap(String userNim) async {
    if (userNim.isEmpty) return {};
    final prefs = await SharedPreferences.getInstance();
    final prefix = 'chat_last_read_${userNim.trim()}_';
    final keys = prefs.getKeys().where((k) => k.startsWith(prefix));
    final map = <String, int>{};
    for (final k in keys) {
      final roomId = k.replaceFirst(prefix, '');
      map[roomId] = prefs.getInt(k) ?? 0;
    }
    return map;
  }

  // Send plain text message with strict 300 character limit
  static Future<bool> sendMessage({
    required String roomId,
    required String message,
  }) async {
    final user = AuthService.currentUser;
    if (user == null) return false;

    final trimmed = message.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.length > 300) {
      debugPrint('Pesan melebihi batas 300 karakter!');
      return false;
    }

    try {
      await client.from('chat_messages').insert({
        'room_id': roomId,
        'sender_nim': user.nim,
        'sender_name': user.name,
        'sender_role': user.role,
        'message': trimmed,
      });
      return true;
    } catch (e) {
      debugPrint('Error sending message: $e');
      return false;
    }
  }

  // Delete message (Admin Only)
  static Future<bool> deleteMessage(int messageId) async {
    final user = AuthService.currentUser;
    if (user == null || !user.isAdmin) return false;

    try {
      await client.from('chat_messages').delete().eq('id', messageId);
      return true;
    } catch (e) {
      debugPrint('Error deleting message: $e');
      return false;
    }
  }

  // Bersihkan pesan chat lama di atas 30 hari (Admin)
  static Future<int> cleanOldMessages({int days = 30}) async {
    final user = AuthService.currentUser;
    if (user == null || !user.isAdmin) return 0;

    final cutoff = DateTime.now().toUtc().subtract(Duration(days: days)).toIso8601String();
    try {
      final res = await client
          .from('chat_messages')
          .delete()
          .lt('created_at', cutoff)
          .select();
      return (res as List).length;
    } catch (e) {
      debugPrint('Error cleaning old messages: $e');
      return 0;
    }
  }

  // Kosongkan seluruh riwayat obrolan di ruangan ini (Admin Only)
  static Future<bool> clearRoomMessages(String roomId) async {
    final user = AuthService.currentUser;
    if (user == null || !user.isAdmin) return false;

    try {
      await client.from('chat_messages').delete().eq('room_id', roomId);
      return true;
    } catch (e) {
      debugPrint('Error clearing room: $e');
      return false;
    }
  }
}
