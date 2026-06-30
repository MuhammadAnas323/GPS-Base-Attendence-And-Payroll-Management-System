import 'package:flutter/material.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../services/firestore_service.dart';

class ChatProvider extends ChangeNotifier {
  final FirestoreService _service = FirestoreService();

  List<ChatModel> _chats = [];
  List<MessageModel> _messages = [];
  bool _isLoading = false;
  String? _error;
  String? _activeChatId;

  List<ChatModel> get chats => _chats;
  List<MessageModel> get messages => _messages;
  bool get isLoading => _isLoading;
  String? get error => _error;

  ChatProvider() {
    _listenToChats();
  }

  void _listenToChats() {
    _service.getChats().listen(
      (data) {
        _chats = data;
        notifyListeners();
      },
      onError: (e) {
        _error = 'Failed to load chats: $e';
        notifyListeners();
      },
    );
  }

  void listenToMessages(String chatId) {
    if (_activeChatId == chatId) return;
    _activeChatId = chatId;
    _isLoading = true;
    notifyListeners();

    _service.getChatMessages(chatId).listen(
      (data) {
        _messages = data;
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _error = 'Failed to load messages: $e';
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void clearMessages() {
    _messages = [];
    _activeChatId = null;
    notifyListeners();
  }

  Future<String> createOrGetChat({
    required String adminId,
    required String employeeId,
    required String employeeName,
    String? employeePhotoUrl,
  }) async {
    return _service.createOrGetChat(
      adminId: adminId,
      employeeId: employeeId,
      employeeName: employeeName,
      employeePhotoUrl: employeePhotoUrl,
    );
  }

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String receiverId,
    required String message,
  }) async {
    try {
      await _service.sendMessage(
        chatId: chatId,
        senderId: senderId,
        receiverId: receiverId,
        message: message,
      );
    } catch (e) {
      _error = 'Failed to send message: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> markAsSeen(String chatId, String currentUserId) async {
    try {
      await _service.markMessagesAsSeen(chatId, currentUserId);
    } catch (_) {}
  }
}
