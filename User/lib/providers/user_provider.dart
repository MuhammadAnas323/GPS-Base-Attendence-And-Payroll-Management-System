import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';
import '../models/shift_model.dart';

class UserProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  UserModel? _userData;
  ShiftModel? _shiftData;
  int _assignedUsersCount = 0;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get userData => _userData;
  ShiftModel? get shiftData => _shiftData;
  int get assignedUsersCount => _assignedUsersCount;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String? get shiftId => _shiftData?.id ?? _userData?.shiftId;

  // Resolved shift timing (Firebase shift doc takes priority over user doc fallback)
  String get shiftStart => _shiftData?.startTime ?? _userData?.shiftStart ?? '09:00';
  String get shiftEnd => _shiftData?.endTime ?? _userData?.shiftEnd ?? '17:00';
  String get shiftName => _shiftData?.name ?? 'Default Shift';

  StreamSubscription<DocumentSnapshot>? _userSub;
  String? _currentUserId;

  /// Start listening to Firestore user document in real-time
  void listenToUser(String userId) {
    if (_currentUserId == userId && _userSub != null) return;
    _currentUserId = userId;
    _userSub?.cancel();

    _isLoading = true;
    notifyListeners();

    _userSub = _firestore
        .collection('Employees')
        .doc(userId)
        .snapshots()
        .listen((doc) async {
      debugPrint('USER_DEBUG: Snapshot incoming for $userId (exists: ${doc.exists})');
      if (doc.exists) {
        final data = doc.data();
        debugPrint('USER_DEBUG: Raw Data for $userId: $data');
        _userData = UserModel.fromFirestore(doc);
        debugPrint('USER_DEBUG: FullName: ${_userData?.fullName}, Email: ${_userData?.email}');
        // Fetch shift data from shifts collection
        await _fetchShiftData(userId, _userData);
      } else {
        debugPrint('USER_DEBUG: Doc NOT found in collection "Employees" for $userId');
        _userData = null;
        _shiftData = null;
      }
      _isLoading = false;
      notifyListeners();
    }, onError: (e) {
      debugPrint('USER_DEBUG: Error listening to user: $e');
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    });
  }

  /// Fetch shift from `shifts` collection.
  /// Priority: shiftId on employee doc → userId match in shifts → employeeId match.
  Future<void> _fetchShiftData(String userId, UserModel? user) async {
    try {
      // 1. Try by shiftId stored on the employee doc
      if (user?.shiftId != null && user!.shiftId!.isNotEmpty) {
        final shiftDoc = await _firestore.collection('shifts').doc(user.shiftId).get();
        if (shiftDoc.exists) {
          _shiftData = ShiftModel.fromFirestore(shiftDoc);
          return;
        }
      }
      // 2. Try by assignedUserIds array inside the shifts collection
      QuerySnapshot q = await _firestore
          .collection('shifts')
          .where('assignedUserIds', arrayContains: userId)
          .limit(1)
          .get();
      if (q.docs.isNotEmpty) {
        _shiftData = ShiftModel.fromFirestore(q.docs.first);
        return;
      }
      // 3. Try by legacy userId field
      QuerySnapshot q2 = await _firestore
          .collection('shifts')
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();
      if (q2.docs.isNotEmpty) {
        _shiftData = ShiftModel.fromFirestore(q2.docs.first);
        return;
      }
      // 4. Try by employeeId field
      QuerySnapshot q3 = await _firestore
          .collection('shifts')
          .where('employeeId', isEqualTo: userId)
          .limit(1)
          .get();
      if (q3.docs.isNotEmpty) {
        _shiftData = ShiftModel.fromFirestore(q3.docs.first);
      } else {
        _shiftData = null;
      }

      // 5. Fetch count of assigned users
      if (_shiftData != null) {
        QuerySnapshot userCountSnap = await _firestore
            .collection('Employees')
            .where('shiftId', isEqualTo: _shiftData!.id)
            .get();
        _assignedUsersCount = userCountSnap.docs.length;
        
        // If the shift doc has an explicit list, use that as secondary source
        // but Firestore count is better if shiftId is set on employees
      } else {
        _assignedUsersCount = 0;
      }
    } catch (e) {
      debugPrint('Error fetching shift data: $e');
      _shiftData = null;
    }
  }

  void stopListening() {
    _userSub?.cancel();
    _userSub = null;
    _currentUserId = null;
    _userData = null;
    _shiftData = null;
  }

  Future<void> updateProfileData(
    String userId, {
    String? fullName,
    String? email,
    String? photoUrl,
    String? imagePath,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      Map<String, dynamic> data = {};
      if (fullName != null) data['fullName'] = fullName;
      if (email != null) data['email'] = email;
      if (photoUrl != null) data['imageUrl'] = photoUrl;
      if (imagePath != null) data['imagePath'] = imagePath;

      if (data.isNotEmpty) {
        // Delete old image if replacing
        if (imagePath != null &&
            _userData?.imagePath != null &&
            _userData!.imagePath != imagePath) {
          try {
            await Supabase.instance.client.storage
                .from('Bucket3')
                .remove([_userData!.imagePath!]);
          } catch (e) {
            debugPrint('Error deleting old image: $e');
          }
        }
        await _firestore.collection('Employees').doc(userId).update(data);
        // Snapshot listener will auto-update _userData
      }
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> removeProfilePhoto(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      if (_userData?.imagePath != null) {
        try {
          await Supabase.instance.client.storage
              .from('Bucket3')
              .remove([_userData!.imagePath!]);
        } catch (e) {
          debugPrint('Error deleting image from Supabase: $e');
        }
      }
      await _firestore.collection('Employees').doc(userId).update({
        'imageUrl': FieldValue.delete(),
        'imagePath': FieldValue.delete(),
      });
      // Snapshot listener will auto-update
    } catch (e) {
      debugPrint('Error removing profile photo: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _userSub?.cancel();
    super.dispose();
  }
}
