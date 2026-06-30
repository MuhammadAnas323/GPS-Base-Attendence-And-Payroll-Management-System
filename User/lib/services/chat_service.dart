import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/chat_model.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<ChatModel>> getChatsStream(String userId) {
    return _firestore
        .collection('chats')
        .where('employeeId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final chats = snap.docs.map((doc) => ChatModel.fromFirestore(doc)).toList();
      // Sort in Dart to avoid index requirement
      chats.sort((a, b) => (b.timestamp ?? Timestamp(0, 0)).compareTo(a.timestamp ?? Timestamp(0, 0)));
      return chats;
    });
  }

  Stream<List<MessageModel>> getMessagesStream(String chatId) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => MessageModel.fromFirestore(doc)).toList());
  }

  Future<void> sendMessage(String chatId, MessageModel message) async {
    final batch = _firestore.batch();
    
    final msgRef = _firestore.collection('chats').doc(chatId).collection('messages').doc();
    batch.set(msgRef, message.toMap());

    final chatRef = _firestore.collection('chats').doc(chatId);
    batch.update(chatRef, {
      'lastMessage': message.message,
      'timestamp': message.timestamp,
    });

    await batch.commit();
  }

  Future<String> getOrCreateChat(String employeeId, String employeeName, String adminId) async {
    final query = await _firestore
        .collection('chats')
        .where('employeeId', isEqualTo: employeeId)
        .where('adminId', isEqualTo: adminId)
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      return query.docs.first.id;
    }

    final newChat = await _firestore.collection('chats').add({
      'adminId': adminId,
      'employeeId': employeeId,
      'employeeName': employeeName,
      'lastMessage': '',
      'timestamp': FieldValue.serverTimestamp(),
    });

    return newChat.id;
  }
}
