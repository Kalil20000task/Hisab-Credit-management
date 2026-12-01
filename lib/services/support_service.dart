// lib/services/support_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';
import 'firebase_service.dart';

/// Support chat between a shop owner and the Hisab team.
///   support_chats/{ownerUID}             – conversation summary + unread counters
///   support_chats/{ownerUID}/messages/*  – the messages (sender: user | admin)
/// Answered from the Hisab Admin app and the admin website; a Cloud Function
/// pushes a notification to the admin's phone for every user message.
class SupportService {
  static final _db = FirebaseFirestore.instance;
  static DocumentReference<Map<String, dynamic>> _chat(String uid) =>
      _db.collection('support_chats').doc(uid);

  /// Saved on the device instantly and delivered when online (fire-and-forget,
  /// like transactions — awaiting the write would hang offline).
  static void send({
    required UserModel? user,
    required String text,
    required String category,
    required String lang,
  }) {
    final uid = FirebaseService.currentUserId!;
    final now = Timestamp.fromDate(DateTime.now());
    final batch = _db.batch();
    batch.set(_chat(uid), {
      'ownerUID': uid,
      'name': user?.name ?? '',
      'email': user?.email ?? FirebaseService.currentUser?.email ?? '',
      'shopName': user?.shopName ?? '',
      'whatsappNumber': user?.whatsappNumber ?? '',
      'lang': lang,
      'status': 'open',
      'lastMessage': text,
      'lastMessageAt': now,
      'lastSender': 'user',
      'lastCategory': category,
      'unreadByAdmin': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(_chat(uid).collection('messages').doc(), {
      'sender': 'user',
      'text': text,
      'category': category,
      'createdAt': now, // when the user wrote it (also offline)
    });
    batch.commit().catchError((_) {});
  }

  /// Messages, oldest first. `pending` = written offline, not delivered yet.
  static Stream<List<ChatMessage>> messages() {
    final uid = FirebaseService.currentUserId;
    if (uid == null) return const Stream.empty();
    return _chat(uid)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots(includeMetadataChanges: true)
        .map((snap) => snap.docs.map(ChatMessage.fromFirestore).toList());
  }

  /// How many replies from the Hisab team the user hasn't seen yet.
  static Stream<int> unreadReplies() {
    final uid = FirebaseService.currentUserId;
    if (uid == null) return Stream.value(0);
    return _chat(uid).snapshots().map((d) => (d.data()?['unreadByUser'] as num?)?.toInt() ?? 0);
  }

  /// Only touches the conversation if it exists and has unread replies
  /// (updating a not-yet-created chat is refused by the security rules).
  static Future<void> markRead() async {
    final uid = FirebaseService.currentUserId;
    if (uid == null) return;
    try {
      final doc = await _chat(uid).get();
      if (((doc.data()?['unreadByUser'] as num?) ?? 0) > 0) {
        await _chat(uid).update({'unreadByUser': 0});
      }
    } catch (_) {}
  }
}
