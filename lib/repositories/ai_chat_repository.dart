import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ai_chat_message.dart';
import '../models/ai_chat_thread.dart';

class AIChatRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference _getChatCollection(String userId) {
    return _firestore.collection('ai_chat').doc(userId).collection('messages');
  }

  CollectionReference _getThreadCollection(String userId) {
    return _firestore.collection('ai_chat').doc(userId).collection('threads');
  }

  /// Incremental stream of chat messages ordered by timestamp ascending
  Stream<List<AIChatMessage>> getChatMessagesStream(String userId, {int limit = 20}) {
    return _getChatCollection(userId)
        .orderBy('timestamp', descending: false)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return AIChatMessage.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  /// Incremental stream of conversation threads ordered by timestamp descending
  Stream<List<AIChatThread>> getChatThreadsStream(String userId, {int limit = 20}) {
    return _getThreadCollection(userId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return AIChatThread.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  /// Save a message to Firestore
  Future<void> saveMessage(String userId, AIChatMessage message) async {
    await _getChatCollection(userId).doc(message.id).set(message.toMap());
  }

  /// Save a conversation thread to Firestore
  Future<void> saveThread(String userId, AIChatThread thread) async {
    await _getThreadCollection(userId).doc(thread.id).set(thread.toMap());
  }

  /// Delete a single conversation thread
  Future<void> deleteThread(String userId, String threadId) async {
    await _getThreadCollection(userId).doc(threadId).delete();
  }

  /// Clear all chat history for a user
  Future<void> clearChatHistory(String userId) async {
    final snapshot = await _getChatCollection(userId).get();
    final threadSnapshot = await _getThreadCollection(userId).get();

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    for (final doc in threadSnapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
