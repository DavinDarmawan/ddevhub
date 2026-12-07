import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/message_model.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../widgets/user_avatar.dart';

class ChatRoomScreen extends StatefulWidget {
  final String roomId;
  final String roomTitle;
  final String? subtitle;

  const ChatRoomScreen({
    super.key,
    required this.roomId,
    required this.roomTitle,
    this.subtitle,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();

  late Stream<List<MessageModel>> _messagesStream;
  List<MessageModel> _cachedMessages = [];
  int _prevCount = 0;
  bool _isSending = false;
  bool _showScrollToBottom = false;

  @override
  void initState() {
    super.initState();
    ChatService.activeRoomId = widget.roomId;
    _messagesStream = ChatService.streamMessages(widget.roomId);

    _scrollController.addListener(() {
      if (_scrollController.hasClients) {
        // Pada ListView reverse: true, offset > 150 berarti user sedang scroll ke atas melihat chat lama
        final show = _scrollController.offset > 150;
        if (show != _showScrollToBottom) {
          setState(() => _showScrollToBottom = show);
        }
      }
    });
  }

  @override
  void didUpdateWidget(ChatRoomScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roomId != widget.roomId) {
      ChatService.activeRoomId = widget.roomId;
      setState(() {
        _cachedMessages = [];
        _prevCount = 0;
        _messagesStream = ChatService.streamMessages(widget.roomId);
      });
    }
  }

  @override
  void dispose() {
    if (ChatService.activeRoomId == widget.roomId) {
      ChatService.activeRoomId = null;
    }
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || text.length > 300) return;

    setState(() => _isSending = true);
    final success = await ChatService.sendMessage(
      roomId: widget.roomId,
      message: text,
    );

    if (success) {
      _messageController.clear();
      _scrollToBottom();
    }
    if (mounted) {
      setState(() => _isSending = false);
    }
  }

  void _confirmDeleteMessage(int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pesan?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: const Text('Sebagai Admin, Anda berhak menghapus pesan yang tidak pantas.', style: TextStyle(fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              await ChatService.deleteMessage(id);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  String _formatDateHeader(DateTime dt) {
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return 'Hari Ini';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (dt.year == yesterday.year && dt.month == yesterday.month && dt.day == yesterday.day) {
      return 'Kemarin';
    }
    return DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = AuthService.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.roomTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
            ),
            if (widget.subtitle != null)
              Text(
                widget.subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
              ),
          ],
        ),
        actions: [
          if (currentUser?.isAdmin == true)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF64748B)),
              onSelected: (val) async {
                if (val == 'clean_30') {
                  final count = await ChatService.cleanOldMessages(days: 30);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Berhasil membersihkan $count chat lama (>30 hari).')),
                    );
                  }
                } else if (val == 'clear_all') {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Kosongkan Obrolan?'),
                      content: const Text('Semua riwayat chat di ruangan ini akan dihapus permanen.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await ChatService.clearRoomMessages(widget.roomId);
                          },
                          child: const Text('Hapus Semua'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await ChatService.clearRoomMessages(widget.roomId);
                  }
                }
              },
              itemBuilder: (ctx) => const [
                PopupMenuItem(
                  value: 'clean_30',
                  child: Row(
                    children: [
                      Icon(Icons.cleaning_services_rounded, size: 18, color: Color(0xFF4F46E5)),
                      SizedBox(width: 10),
                      Text('Bersihkan Chat > 30 Hari', style: TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'clear_all',
                  child: Row(
                    children: [
                      Icon(Icons.delete_sweep_rounded, size: 18, color: Colors.red),
                      SizedBox(width: 10),
                      Text('Kosongkan Ruangan Ini', style: TextStyle(fontSize: 13, color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          // Info Banner Chip
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt_rounded, size: 14, color: Color(0xFF6366F1)),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '50 pesan terbaru • Auto-cleanup >30 hari',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),

          // Message List Stream with Smooth Reverse-Scroll
          Expanded(
            child: StreamBuilder<List<MessageModel>>(
              stream: _messagesStream,
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data != null) {
                  _cachedMessages = snapshot.data!;
                  if (_cachedMessages.isNotEmpty) {
                    final latest = _cachedMessages.last;
                    final myNim = currentUser?.nim;
                    if (myNim != null && myNim.isNotEmpty) {
                      ChatService.markRoomAsRead(myNim, widget.roomId, latest.id);
                    }
                  }
                  if (_cachedMessages.length != _prevCount) {
                    _prevCount = _cachedMessages.length;
                    // Jika user berada di dekat bagian bawah (chat terbaru), otomatis tetap di bawah
                    if (_scrollController.hasClients && _scrollController.offset < 100) {
                      _scrollToBottom();
                    }
                  }
                }

                if (snapshot.connectionState == ConnectionState.waiting && _cachedMessages.isEmpty) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF4F46E5)));
                }

                final messages = _cachedMessages;
                if (messages.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: const BoxDecoration(color: Color(0xFFEEF2FF), shape: BoxShape.circle),
                            child: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF4F46E5), size: 32),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Belum Ada Pesan',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Jadilah yang pertama mengirim pesan di sini!',
                            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Stack(
                  children: [
                    ListView.builder(
                      controller: _scrollController,
                      reverse: true, // index 0 selalu di bagian paling bawah (pesan paling baru)
                      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        // Karena reverse: true, index 0 adalah pesan paling baru
                        final chronIndex = messages.length - 1 - index;
                        final msg = messages[chronIndex];
                        final isMe = msg.senderNim == currentUser?.nim;
                        final timeStr = DateFormat('HH:mm').format(msg.createdAt);

                        // Periksa apakah perlu menampilkan pembatas tanggal (Date Header)
                        bool showDateHeader = false;
                        if (chronIndex == 0) {
                          showDateHeader = true;
                        } else {
                          final prevMsg = messages[chronIndex - 1];
                          final prevDate = prevMsg.createdAt;
                          final currDate = msg.createdAt;
                          if (prevDate.year != currDate.year ||
                              prevDate.month != currDate.month ||
                              prevDate.day != currDate.day) {
                            showDateHeader = true;
                          }
                        }

                        final dateLabel = _formatDateHeader(msg.createdAt);

                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (showDateHeader)
                              Container(
                                margin: const EdgeInsets.symmetric(vertical: 10),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE2E8F0),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  dateLabel,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ),
                            GestureDetector(
                              onLongPress: currentUser?.isAdmin == true ? () => _confirmDeleteMessage(msg.id) : null,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (!isMe) ...[
                                      UserAvatar(
                                        nim: msg.senderNim,
                                        name: msg.senderName,
                                        radius: 15,
                                        isAdmin: msg.isAdmin,
                                      ),
                                      const SizedBox(width: 8),
                                    ],

                                    // Message Bubble
                                    Flexible(
                                      child: Container(
                                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                                        decoration: BoxDecoration(
                                          color: isMe ? const Color(0xFF4F46E5) : Colors.white,
                                          borderRadius: BorderRadius.only(
                                            topLeft: const Radius.circular(16),
                                            topRight: const Radius.circular(16),
                                            bottomLeft: Radius.circular(isMe ? 16 : 4),
                                            bottomRight: Radius.circular(isMe ? 4 : 16),
                                          ),
                                          border: isMe ? null : Border.all(color: const Color(0xFFE2E8F0)),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.03),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                          children: [
                                            if (!isMe) ...[
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      msg.senderName,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
                                                    ),
                                                  ),
                                                  if (msg.isAdmin) ...[
                                                    const SizedBox(width: 5),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                                      decoration: BoxDecoration(
                                                        color: const Color(0xFFF3E8FF),
                                                        borderRadius: BorderRadius.circular(4),
                                                      ),
                                                      child: const Text(
                                                        'ADMIN',
                                                        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Color(0xFF7C3AED)),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 3),
                                            ],
                                            Text(
                                              msg.message,
                                              style: TextStyle(
                                                fontSize: 13,
                                                height: 1.35,
                                                color: isMe ? Colors.white : const Color(0xFF0F172A),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              timeStr,
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: isMe ? Colors.white.withValues(alpha: 0.7) : const Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),

                    // Floating Scroll-To-Bottom Button (Muncul jika user scroll ke atas)
                    if (_showScrollToBottom)
                      Positioned(
                        right: 16,
                        bottom: 12,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: _scrollToBottom,
                            borderRadius: BorderRadius.circular(25),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.12),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.keyboard_arrow_down_rounded, size: 22, color: Color(0xFF4F46E5)),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),

          // Bottom Input Bar with Strict 300 Characters Limit
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: TextField(
                      controller: _messageController,
                      focusNode: _focusNode,
                      maxLength: 300,
                      maxLines: 4,
                      minLines: 1,
                      style: const TextStyle(fontSize: 13),
                      decoration: const InputDecoration(
                        hintText: 'Ketik pesan (maks 300 karakter)...',
                        hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                        contentPadding: EdgeInsets.fromLTRB(14, 10, 14, 8),
                        border: InputBorder.none,
                        counterText: '',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _messageController,
                  builder: (context, value, _) {
                    final len = value.text.length;
                    final canSend = value.text.trim().isNotEmpty && len <= 300 && !_isSending;

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$len/300',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: len > 280 ? Colors.red : const Color(0xFF94A3B8),
                          ),
                        ),
                        const SizedBox(height: 4),
                        IconButton.filled(
                          onPressed: canSend ? _sendMessage : null,
                          icon: _isSending
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Icon(Icons.send_rounded, size: 18),
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFF4F46E5),
                            disabledBackgroundColor: const Color(0xFFE2E8F0),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}