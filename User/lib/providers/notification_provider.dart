import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';

class NotificationProvider extends ChangeNotifier {
  final NotificationService _notificationService = NotificationService();
  
  List<NotificationModel> _notifications = [];
  bool _isLoading = false;
  StreamSubscription<List<NotificationModel>>? _notificationSub;

  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading;

  void setupNotifications(String userId) {
    _isLoading = true;
    notifyListeners();
    
    _notificationSub?.cancel();
    _notificationSub = _notificationService.getNotifications(userId).listen((newNotifications) {
      _notifications = newNotifications;
      _isLoading = false;
      notifyListeners();
    }, onError: (error) {
      debugPrint('Notification Stream Error: $error');
      _isLoading = false;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _notificationSub?.cancel();
    super.dispose();
  }
}
