import 'package:cloud_firestore/cloud_firestore.dart';

class SupportThreadModel {
  SupportThreadModel({
    required this.threadId,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.createdAt,
    required this.updatedAt,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.lastSenderRole,
    required this.isOpen,
    required this.unreadCountForAdmin,
    required this.unreadCountForUser,
  });

  final String threadId;
  final String userId;
  final String userName;
  final String userEmail;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final String lastSenderRole;
  final bool isOpen;
  final int unreadCountForAdmin;
  final int unreadCountForUser;

  bool get hasUnreadForAdmin => unreadCountForAdmin > 0;
  bool get hasUnreadForUser => unreadCountForUser > 0;

  factory SupportThreadModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};

    return SupportThreadModel(
      threadId: (data['threadId'] ?? doc.id).toString(),
      userId: (data['userId'] ?? '').toString(),
      userName: (data['userName'] ?? '').toString(),
      userEmail: (data['userEmail'] ?? '').toString(),
      createdAt: _toDateTime(data['createdAt']),
      updatedAt: _toDateTime(data['updatedAt']),
      lastMessage: (data['lastMessage'] ?? '').toString(),
      lastMessageAt: _toNullableDateTime(data['lastMessageAt']),
      lastSenderRole: (data['lastSenderRole'] ?? '').toString(),
      isOpen: (data['isOpen'] as bool?) ?? true,
      unreadCountForAdmin: _toInt(data['unreadCountForAdmin']),
      unreadCountForUser: _toInt(data['unreadCountForUser']),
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

DateTime? _toNullableDateTime(dynamic input) {
  if (input == null) {
    return null;
  }
  if (input is Timestamp) {
    return input.toDate();
  }
  if (input is DateTime) {
    return input;
  }
  if (input is String) {
    return DateTime.tryParse(input);
  }
  return null;
}

int _toInt(dynamic input) {
  if (input is int) {
    return input;
  }
  if (input is num) {
    return input.round();
  }
  return int.tryParse(input?.toString() ?? '') ?? 0;
}
