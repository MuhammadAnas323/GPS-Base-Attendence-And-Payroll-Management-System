import 'package:cloud_firestore/cloud_firestore.dart';

class ChatModel {
  final String id;
  final String adminId;
  final String employeeId;
  final String employeeName;
  final String? lastMessage;
  final Timestamp? timestamp;

  ChatModel({
    required this.id,
    required this.adminId,
    required this.employeeId,
    required this.employeeName,
    this.lastMessage,
    this.timestamp,
  });

  factory ChatModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return ChatModel(
      id: doc.id,
      adminId: data['adminId'] ?? '',
      employeeId: data['employeeId'] ?? '',
      employeeName: data['employeeName'] ?? '',
      lastMessage: data['lastMessage'],
      timestamp: data['timestamp'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'adminId': adminId,
      'employeeId': employeeId,
      'employeeName': employeeName,
      'lastMessage': lastMessage,
      'timestamp': timestamp,
    };
  }
}

class MessageModel {
  final String? id;
  final String senderId;
  final String receiverId;
  final String message;
  final bool seen;
  final Timestamp timestamp;

  MessageModel({
    this.id,
    required this.senderId,
    required this.receiverId,
    required this.message,
    this.seen = false,
    required this.timestamp,
  });

  factory MessageModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return MessageModel(
      id: doc.id,
      senderId: data['senderId'] ?? '',
      receiverId: data['receiverId'] ?? '',
      message: data['message'] ?? '',
      seen: data['seen'] ?? false,
      timestamp: data['timestamp'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'receiverId': receiverId,
      'message': message,
      'seen': seen,
      'timestamp': timestamp,
    };
  }
}
