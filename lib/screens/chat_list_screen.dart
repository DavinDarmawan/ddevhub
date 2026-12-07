import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/user_model.dart';
import '../models/message_model.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../widgets/user_avatar.dart';
import 'chat_room_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  late Future<List<UserModel>> _usersFuture;
  late Stream<List<MessageModel>> _recentMessagesStream;
  Map<String, int> _lastReadMap = {};
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _usersFuture = AuthService.fetchUsers();
    _recentMessagesStream = ChatService.streamAllRecentMessages();
    _loadLastReadMap();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadLastReadMap() async {
    final me = AuthService.currentUser;
    if (me != null && me.nim.isNotEmpty) {
      final map = await ChatService.getAllLastReadMap(me.nim);
      if (mounted) {
        setState(() {
          _lastReadMap = map;
        });
      }
    }
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return DateFormat('HH:mm').format(dt);
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (dt.year == yesterday.year && dt.month == yesterday.month && dt.day == yesterday.day) {
      return 'Kemarin';
    }
    return DateFormat('dd/MM').format(dt);
  }

  void _openCommunityChat(int latestId) async {
    final me = AuthService.currentUser;
    if (me != null && latestId > 0) {
      await ChatService.markRoomAsRead(me.nim, 'community', latestId);
      _loadLastReadMap();
    }

    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ChatRoomScreen(
          roomId: 'community',
          roomTitle: '📢 Chat Komunitas UTB',
          subtitle: 'Forum Diskusi Terbuka Seluruh Mahasiswa',
        ),
      ),
    );
    _loadLastReadMap();
  }

  void _openPrivateChat(UserModel otherUser, int latestId) async {
    final me = AuthService.currentUser;
    if (me == null) return;

    final roomId = ChatService.getDmRoomId(me.nim, otherUser.nim);
    if (latestId > 0) {
      await ChatService.markRoomAsRead(me.nim, roomId, latestId);
      _loadLastReadMap();
    }

    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatRoomScreen(
          roomId: roomId,
          roomTitle: otherUser.name,
          subtitle: '${otherUser.className ?? "Mahasiswa"} • ${otherUser.nim}',
        ),
      ),
    );
    _loadLastReadMap();
  }

  @override
  Widget build(BuildContext context) {
    final me = AuthService.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        title: const Text(
          'Obrolan & Diskusi',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF4F46E5)),
            tooltip: 'Perbarui Obrolan',
            onPressed: () {
              setState(() {
                _usersFuture = AuthService.fetchUsers();
                _loadLastReadMap();
              });
            },
          ),
        ],
      ),
      body: StreamBuilder<List<MessageModel>>(
        stream: _recentMessagesStream,
        builder: (context, msgSnapshot) {
          final allMessages = msgSnapshot.data ?? [];

          // 1. Data Komunitas
          final communityMessages = allMessages.where((m) => m.roomId == 'community').toList();
          final communityLastMsg = communityMessages.isNotEmpty ? communityMessages.first : null;
          final communityLastReadId = _lastReadMap['community'] ?? 0;
          final communityUnreadCount = me == null
              ? 0
              : communityMessages.where((m) => m.senderNim != me.nim && m.id > communityLastReadId).length;

          return RefreshIndicator(
            color: const Color(0xFF4F46E5),
            onRefresh: () async {
              setState(() {
                _usersFuture = AuthService.fetchUsers();
              });
              await Future.wait([_usersFuture, _loadLastReadMap()]);
            },
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                // 1. Community Chat Card Banner
                GestureDetector(
                  onTap: () => _openCommunityChat(communityLastMsg?.id ?? 0),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF4F46E5).withValues(alpha: 0.28),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.forum_rounded, color: Colors.white, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text(
                                    'Chat Komunitas',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.25),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'PUBLIK',
                                      style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                communityLastMsg != null
                                    ? '${communityLastMsg.senderNim == me?.nim ? "Anda" : communityLastMsg.senderName}: ${communityLastMsg.message}'
                                    : 'Ruang obrolan bersama seluruh mahasiswa & admin',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 12,
                                  fontWeight: communityUnreadCount > 0 ? FontWeight.w700 : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (communityLastMsg != null)
                              Text(
                                _formatTime(communityLastMsg.createdAt),
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 10, fontWeight: FontWeight.w600),
                              ),
                            const SizedBox(height: 4),
                            if (communityUnreadCount > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444),
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 4, offset: const Offset(0, 2)),
                                  ],
                                ),
                                child: Text(
                                  communityUnreadCount > 99 ? '99+' : '$communityUnreadCount',
                                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
                                ),
                              )
                            else
                              const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 14),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),

                // 2. Search & Header Obrolan Pribadi
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '💬 Chat Pribadi (Direct Message)',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Real-time',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF4F46E5)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Obrolan masuk otomatis muncul di urutan paling atas dengan jumlah pesan baru.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 12),

                // Search Bar
                TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Cari teman atau admin...',
                    hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                    prefixIcon: const Icon(Icons.search, size: 18, color: Color(0xFF94A3B8)),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 16, color: Color(0xFF94A3B8)),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                ),
                const SizedBox(height: 14),

                // 3. Users List Sorted by Recent Messages & Unread
                FutureBuilder<List<UserModel>>(
                  future: _usersFuture,
                  builder: (context, userSnapshot) {
                    if (userSnapshot.connectionState == ConnectionState.waiting && !userSnapshot.hasData) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: CircularProgressIndicator(color: Color(0xFF4F46E5)),
                        ),
                      );
                    }

                    final users = (userSnapshot.data ?? []).where((u) => u.nim != me?.nim).toList();

                    if (users.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: const Center(
                          child: Text(
                            'Belum ada mahasiswa lain yang terdaftar.\nAdmin dapat menambahkan mahasiswa baru di tab Admin.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.5),
                          ),
                        ),
                      );
                    }

                    // Buat struktur data item per kontak untuk sorting
                    final contactItems = users.map((u) {
                      final roomId = me != null ? ChatService.getDmRoomId(me.nim, u.nim) : '';
                      final dmMessages = allMessages.where((m) => m.roomId == roomId).toList();
                      final lastMsg = dmMessages.isNotEmpty ? dmMessages.first : null;
                      final lastReadId = _lastReadMap[roomId] ?? 0;
                      final unreadCount = (me == null || lastMsg == null)
                          ? 0
                          : dmMessages.where((m) => m.senderNim != me.nim && m.id > lastReadId).length;

                      return _ContactEntry(
                        user: u,
                        roomId: roomId,
                        lastMessage: lastMsg,
                        unreadCount: unreadCount,
                      );
                    }).where((entry) {
                      if (_searchQuery.isEmpty) return true;
                      final q = _searchQuery;
                      return entry.user.name.toLowerCase().contains(q) ||
                          entry.user.nim.toLowerCase().contains(q) ||
                          (entry.user.className ?? '').toLowerCase().contains(q);
                    }).toList();

                    // SORTING: Pesan terbaru selalu muncul di paling atas!
                    contactItems.sort((a, b) {
                      // Jika a punya pesan dan b punya pesan, bandingkan waktu pesan terbaru
                      if (a.lastMessage != null && b.lastMessage != null) {
                        return b.lastMessage!.createdAt.compareTo(a.lastMessage!.createdAt);
                      }
                      // Jika a punya pesan dan b belum pernah chat, a duluan
                      if (a.lastMessage != null && b.lastMessage == null) {
                        return -1;
                      }
                      // Jika b punya pesan dan a belum pernah chat, b duluan
                      if (a.lastMessage == null && b.lastMessage != null) {
                        return 1;
                      }
                      // Jika sama-sama belum pernah chat, urutkan berdasarkan nama
                      return a.user.name.compareTo(b.user.name);
                    });

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: contactItems.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final entry = contactItems[index];
                        final u = entry.user;
                        final lastMsg = entry.lastMessage;
                        final unreadCount = entry.unreadCount;
                        final hasUnread = unreadCount > 0;

                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: hasUnread ? const Color(0xFFC7D2FE) : const Color(0xFFE2E8F0),
                              width: hasUnread ? 1.5 : 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: hasUnread
                                    ? const Color(0xFF4F46E5).withValues(alpha: 0.08)
                                    : Colors.black.withValues(alpha: 0.02),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ListTile(
                            onTap: () => _openPrivateChat(u, lastMsg?.id ?? 0),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                            leading: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                UserAvatar(
                                  nim: u.nim,
                                  name: u.name,
                                  radius: 22,
                                  isAdmin: u.isAdmin,
                                ),
                                if (hasUnread)
                                  Positioned(
                                    right: -2,
                                    top: -2,
                                    child: Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF4F46E5),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    u.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: hasUnread ? FontWeight.w800 : FontWeight.bold,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                if (u.isAdmin) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF3E8FF),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'ADMIN',
                                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF7C3AED)),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                lastMsg != null
                                    ? '${lastMsg.senderNim == me?.nim ? "Anda: " : ""}${lastMsg.message}'
                                    : '${u.className ?? "Mahasiswa"} • ${u.nim}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: hasUnread ? FontWeight.w700 : FontWeight.normal,
                                  color: hasUnread ? const Color(0xFF0F172A) : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (lastMsg != null)
                                  Text(
                                    _formatTime(lastMsg.createdAt),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: hasUnread ? FontWeight.bold : FontWeight.w500,
                                      color: hasUnread ? const Color(0xFF4F46E5) : const Color(0xFF94A3B8),
                                    ),
                                  ),
                                const SizedBox(height: 4),
                                if (hasUnread)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF4F46E5),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      unreadCount > 99 ? '99+' : '$unreadCount',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  )
                                else
                                  const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFFCBD5E1), size: 12),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ContactEntry {
  final UserModel user;
  final String roomId;
  final MessageModel? lastMessage;
  final int unreadCount;

  _ContactEntry({
    required this.user,
    required this.roomId,
    this.lastMessage,
    required this.unreadCount,
  });
}
