import 'package:flutter/foundation.dart';
import '../models/chat_model.dart';
import '../services/chat_service.dart';

class ChatProvider extends ChangeNotifier {
  final ChatService _chatService = ChatService();

  List<ChatModel> _chats = [];
  bool _isLoading = false;

  List<ChatModel> get chats => _chats;
  bool get isLoading => _isLoading;

  void listenToChats(String userId) {
    _isLoading = true;
    _chatService.getChatsStream(userId).listen((data) {
      _chats = data;
      _isLoading = false;
      notifyListeners();
    });
  }

  Stream<List<MessageModel>> getMessages(String chatId) {
    return _chatService.getMessagesStream(chatId);
  }

  Future<void> sendMessage(String chatId, MessageModel message) async {
    await _chatService.sendMessage(chatId, message);
  }

  Future<String> getChatId(String employeeId, String employeeName, String adminId) async {
    return await _chatService.getOrCreateChat(employeeId, employeeName, adminId);
  }
}
