import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../models/employee_model.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  EmployeeModel? _currentAdmin;
  bool _isLoading = true;
  String? _error;

  EmployeeModel? get currentAdmin => _currentAdmin;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _currentAdmin != null;

  AuthProvider() {
    _init();
  }

  void _init() {
    // Listen to Firebase auth state changes for auto-login persistence
    _authService.authStateChanges.listen((User? user) async {
      _isLoading = true;
      notifyListeners();

      if (user != null) {
        _currentAdmin = await _fetchAdminFromFirestore(user.uid);
      } else {
        _currentAdmin = null;
      }

      _isLoading = false;
      notifyListeners();
      debugPrint('DEBUG: Auth State Changed. Authenticated: $isAuthenticated. Photo: ${_currentAdmin?.photoUrl}');
    });
  }

  /// Fetches admin data from Firestore, checking both 'admins' and 'admin' collections.
  Future<EmployeeModel?> _fetchAdminFromFirestore(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('admins').doc(uid).get();
      if (!doc.exists) {
        doc = await _firestore.collection('admin').doc(uid).get();
      }
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        debugPrint('DEBUG: Fetched admin from Firestore. photoUrl=${data['photoUrl']}');
        return EmployeeModel.fromFirestore(doc);
      }
    } catch (e) {
      debugPrint('DEBUG ERROR: Failed to fetch admin from Firestore: $e');
    }
    return null;
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _currentAdmin = await _authService.signInWithEmailAndPassword(email, password);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(String email, String password, String name) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _currentAdmin = await _authService.registerWithEmailAndPassword(email, password, name);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Refreshes admin data from Firestore and notifies listeners.
  /// Call after any profile update (photo upload, save, delete).
  Future<void> refreshCurrentAdmin() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _currentAdmin = await _fetchAdminFromFirestore(uid);
    notifyListeners();
    debugPrint('DEBUG: AuthProvider refreshed. photoUrl=${_currentAdmin?.photoUrl}');
  }

  /// Instantly updates the photo URL in memory without a Firestore round-trip.
  /// Use immediately after upload to update the UI before the Firestore fetch completes.
  void updatePhotoLocally(String? photoUrl, String? photoPath) {
    if (_currentAdmin == null) return;
    _currentAdmin = _currentAdmin!.copyWith(
      photoUrl: photoUrl,
      photoPath: photoPath,
    );
    notifyListeners();
    debugPrint('DEBUG: AuthProvider photo updated locally. photoUrl=$photoUrl');
  }

  /// Clears the photo URL in memory (used after deletion).
  void clearPhotoLocally() {
    if (_currentAdmin == null) return;
    _currentAdmin = EmployeeModel(
      id: _currentAdmin!.id,
      name: _currentAdmin!.name,
      email: _currentAdmin!.email,
      role: _currentAdmin!.role,
      department: _currentAdmin!.department,
      designation: _currentAdmin!.designation,
      isActive: _currentAdmin!.isActive,
      deviceId: _currentAdmin!.deviceId,
      assignedShiftIds: _currentAdmin!.assignedShiftIds,
      photoUrl: null,
      photoPath: null,
      joinedAt: _currentAdmin!.joinedAt,
      assignedLocationIds: _currentAdmin!.assignedLocationIds,
    );
    notifyListeners();
    debugPrint('DEBUG: AuthProvider photo cleared locally.');
  }

  Future<void> logout() async {
    await _authService.signOut();
    _currentAdmin = null;
    notifyListeners();
  }
}
