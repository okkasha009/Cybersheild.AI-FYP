import 'package:cloud_firestore/cloud_firestore.dart';

class SupportMessageModel {
  SupportMessageModel({
    required this.messageId,
    required this.threadId,
    required this.senderId,
    required this.senderRole,
    required this.text,
    required this.createdAt,
    required this.isRead,
  });

  final String messageId;
  final String threadId;
  final String senderId;
  final String senderRole;
  final String text;
  final DateTime createdAt;
  final bool isRead;

  bool get isFromUser => senderRole.toLowerCase() == 'user';
  bool get isFromAdmin => senderRole.toLowerCase() == 'admin';

  factory SupportMessageModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};

    return SupportMessageModel(
      messageId: (data['messageId'] ?? doc.id).toString(),
      threadId: (data['threadId'] ?? '').toString(),
      senderId: (data['senderId'] ?? '').toString(),
      senderRole: (data['senderRole'] ?? '').toString(),
      text: (data['text'] ?? '').toString(),
      createdAt: _toDateTime(data['createdAt']),
      isRead: (data['isRead'] as bool?) ?? false,
    );
  }
}

DateTime _toDateTime(dynamic input) {
  if (input is Timestamp) {
    return input.toDate();
  }
  if (input is DateTime) {
    return input;
  }
  if (input is String) {
    return DateTime.tryParse(input) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
  return DateTime.fromMillisecondsSinceEpoch(0);
}
