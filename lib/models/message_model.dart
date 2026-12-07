class MessageModel {
  final int id;
  final String roomId;
  final String senderNim;
  final String senderName;
  final String senderRole;
  final String message;
  final DateTime createdAt;

  MessageModel({
    required this.id,
    required this.roomId,
    required this.senderNim,
    required this.senderName,
    required this.senderRole,
    required this.message,
    required this.createdAt,
  });

  bool get isAdmin => senderRole == 'admin';

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id'] as int? ?? 0,
      roomId: json['room_id'] as String? ?? 'community',
      senderNim: json['sender_nim'] as String? ?? '',
      senderName: json['sender_name'] as String? ?? 'Anonim',
      senderRole: json['sender_role'] as String? ?? 'student',
      message: json['message'] as String? ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : DateTime.now(),
    );
  }
}
