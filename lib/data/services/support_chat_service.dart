import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cybershield_ai/data/models/support_message_model.dart';
import 'package:cybershield_ai/data/models/support_thread_model.dart';

class SupportChatService {
  SupportChatService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _threadsRef =>
      _firestore.collection('support_threads');

  String buildThreadIdForUser(String userId) => userId;

  Future<SupportThreadModel> ensureUserThread({
    required String userId,
    required String userName,
    required String userEmail,
  }) async {
    final threadId = buildThreadIdForUser(userId);
    final threadDocRef = _threadsRef.doc(threadId);

    final profile = await _resolveUserProfile(
      userId: userId,
      fallbackName: userName,
      fallbackEmail: userEmail,
    );

    final now = Timestamp.now();
    final existingDoc = await threadDocRef.get();

    if (!existingDoc.exists) {
      await threadDocRef.set({
        'threadId': threadId,
        'userId': userId,
        'userName': profile.name,
        'userEmail': profile.email,
        'createdAt': now,
        'updatedAt': now,
        'lastMessage': '',
        'lastMessageAt': null,
        'lastSenderRole': '',
        'isOpen': true,
        'unreadCountForAdmin': 0,
        'unreadCountForUser': 0,
      });
    } else {
      await threadDocRef.set({
        'threadId': threadId,
        'userId': userId,
        'userName': profile.name,
        'userEmail': profile.email,
        'updatedAt': now,
      }, SetOptions(merge: true));
    }

    final updatedDoc = await threadDocRef.get();
    return SupportThreadModel.fromFirestore(updatedDoc);
  }

  Stream<List<SupportThreadModel>> watchAdminThreads() {
    return _threadsRef.orderBy('updatedAt', descending: true).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs
          .map(SupportThreadModel.fromFirestore)
          .toList(growable: false);
    });
  }

  Stream<List<SupportThreadModel>> watchUnreadAdminThreads() {
    return watchAdminThreads().map((threads) {
      return threads
          .where((thread) => thread.unreadCountForAdmin > 0)
          .toList(growable: false);
    });
  }

  Stream<int> watchUnreadAdminNotificationCount() {
    return watchUnreadAdminThreads().map((threads) {
      return threads.fold<int>(
        0,
        (totalUnread, thread) => totalUnread + thread.unreadCountForAdmin,
      );
    });
  }

  Stream<SupportThreadModel?> watchThread(String threadId) {
    return _threadsRef.doc(threadId).snapshots().map((doc) {
      if (!doc.exists) {
        return null;
      }
      return SupportThreadModel.fromFirestore(doc);
    });
  }

  Stream<List<SupportMessageModel>> watchMessages(String threadId) {
    return _threadsRef
        .doc(threadId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map(SupportMessageModel.fromFirestore)
              .toList(growable: false);
        });
  }

  Future<void> sendUserMessage({
    required String threadId,
    required String userId,
    required String text,
  }) async {
    await _sendMessage(
      threadId: threadId,
      senderId: userId,
      senderRole: 'user',
      text: text,
    );
  }

  Future<void> sendAdminMessage({
    required String threadId,
    required String text,
    String senderId = 'admin',
  }) async {
    await _sendMessage(
      threadId: threadId,
      senderId: senderId,
      senderRole: 'admin',
      text: text,
    );
  }

  Future<void> markThreadReadForAdmin(String threadId) async {
    await _threadsRef.doc(threadId).set({
      'unreadCountForAdmin': 0,
    }, SetOptions(merge: true));

    await _markMessagesAsRead(
      threadId: threadId,
      expectedSenderRole: 'user',
    );
  }

  Future<void> markThreadReadForUser(String threadId) async {
    await _threadsRef.doc(threadId).set({
      'unreadCountForUser': 0,
    }, SetOptions(merge: true));

    await _markMessagesAsRead(
      threadId: threadId,
      expectedSenderRole: 'admin',
    );
  }

  Future<void> _sendMessage({
    required String threadId,
    required String senderId,
    required String senderRole,
    required String text,
  }) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) {
      return;
    }

    final threadRef = _threadsRef.doc(threadId);
    final messageRef = threadRef.collection('messages').doc();
    final now = Timestamp.now();

    final messageData = {
      'messageId': messageRef.id,
      'threadId': threadId,
      'senderId': senderId,
      'senderRole': senderRole,
      'text': trimmedText,
      'createdAt': now,
      'isRead': false,
    };

    final threadUpdate = <String, dynamic>{
      'threadId': threadId,
      'updatedAt': now,
      'lastMessage': trimmedText,
      'lastMessageAt': now,
      'lastSenderRole': senderRole,
      'isOpen': true,
    };

    if (senderRole == 'user') {
      threadUpdate['unreadCountForAdmin'] = FieldValue.increment(1);
      threadUpdate['unreadCountForUser'] = 0;
    } else {
      threadUpdate['unreadCountForUser'] = FieldValue.increment(1);
      threadUpdate['unreadCountForAdmin'] = 0;
    }

    final batch = _firestore.batch();
    batch.set(messageRef, messageData);
    batch.set(threadRef, threadUpdate, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> _markMessagesAsRead({
    required String threadId,
    required String expectedSenderRole,
  }) async {
    final unreadSnapshot = await _threadsRef
        .doc(threadId)
        .collection('messages')
        .where('isRead', isEqualTo: false)
        .limit(300)
        .get();

    if (unreadSnapshot.docs.isEmpty) {
      return;
    }

    final docsToUpdate = unreadSnapshot.docs.where((doc) {
      final senderRole = (doc.data()['senderRole'] ?? '').toString();
      return senderRole.toLowerCase() == expectedSenderRole;
    }).toList(growable: false);

    if (docsToUpdate.isEmpty) {
      return;
    }

    final batch = _firestore.batch();
    for (final messageDoc in docsToUpdate) {
      batch.update(messageDoc.reference, {
        'isRead': true,
      });
    }
    await batch.commit();
  }

  Future<_SupportUserProfile> _resolveUserProfile({
    required String userId,
    required String fallbackName,
    required String fallbackEmail,
  }) async {
    String resolvedName = fallbackName.trim();
    String resolvedEmail = fallbackEmail.trim();

    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final data = userDoc.data();
      if (data != null) {
        final fullName = (data['fullName'] ?? data['name'] ?? '').toString();
        final email = (data['email'] ?? '').toString();

        if (fullName.trim().isNotEmpty) {
          resolvedName = fullName.trim();
        }
        if (email.trim().isNotEmpty) {
          resolvedEmail = email.trim();
        }
      }
    } catch (_) {
      // Keep auth fallbacks if profile lookup fails.
    }

    if (resolvedName.isEmpty) {
      resolvedName = 'User';
    }

    return _SupportUserProfile(name: resolvedName, email: resolvedEmail);
  }
}

class _SupportUserProfile {
  const _SupportUserProfile({
    required this.name,
    required this.email,
  });

  final String name;
  final String email;
}
