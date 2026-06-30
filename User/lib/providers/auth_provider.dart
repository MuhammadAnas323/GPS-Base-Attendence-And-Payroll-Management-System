import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  User? _user;
  bool _isLoading = false;
  bool _initialChecked = false;
  String? _errorMessage;

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get initialChecked => _initialChecked;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;

  StreamSubscription<User?>? _authSub;

  AuthProvider() {
    _authSub = _authService.authStateChanges.listen((user) {
      _user = user;
      _initialChecked = true;
      notifyListeners();
    });
  }

  Future<String> _getDeviceId() async {
    try {
      if (!kIsWeb && Platform.isAndroid) {
        var info = await _deviceInfo.androidInfo;
        return info.id;
      } else if (!kIsWeb && Platform.isIOS) {
        var info = await _deviceInfo.iosInfo;
        return info.identifierForVendor ?? 'unknown_ios_id';
      }
    } catch (_) {}
    return 'unknown_device_id';
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      String deviceId = await _getDeviceId();
      _user = await _authService.loginUser(
        email: email,
        password: password,
        currentDeviceId: deviceId,
      );
      return _user != null;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      String deviceId = await _getDeviceId();
      _user = await _authService.registerUser(
        email: email,
        password: password,
        fullName: fullName,
        currentDeviceId: deviceId,
      );
      return _user != null;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
  }

  Future<void> resetPassword(String email) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _authService.resetPassword(email: email);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
