import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/location_model.dart';

class LocationProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  LocationModel? _assignedLocation;
  bool _isLoading = false;
  String? _errorMessage;

  LocationModel? get assignedLocation => _assignedLocation;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  StreamSubscription<QuerySnapshot>? _locationSub;
  String? _currentUserId;

  /// Listen for assigned location in real-time
  void listenToLocation(String userId, {String? assignedLocationId, String? email}) {
    if (_currentUserId == userId && _locationSub != null) return;
    _currentUserId = userId;
    _locationSub?.cancel();

    _isLoading = true;
    notifyListeners();

    // Priority 1: direct assignedLocationId on user doc
    if (assignedLocationId != null && assignedLocationId.isNotEmpty) {
      _locationSub = _firestore
          .collection('locations')
          .where(FieldPath.documentId, isEqualTo: assignedLocationId)
          .snapshots()
          .listen((snap) {
        if (snap.docs.isNotEmpty) {
          _assignedLocation = LocationModel.fromFirestore(snap.docs.first);
        } else {
          _assignedLocation = null;
        }
        _isLoading = false;
        notifyListeners();
      }, onError: (e) {
        _errorMessage = e.toString();
        _isLoading = false;
        notifyListeners();
      });
      return;
    }

    // Priority 2: locations where assignedUserIds contains userId
    _locationSub = _firestore
        .collection('locations')
        .where('assignedUserIds', arrayContains: userId)
        .snapshots()
        .listen((snap) {
      if (snap.docs.isNotEmpty) {
        _assignedLocation = LocationModel.fromFirestore(snap.docs.first);
        _isLoading = false;
        notifyListeners();
      } else {
        // Priority 3: singular assignedUserId (legacy)
        _tryLegacyLocationFetch(userId, email);
      }
    }, onError: (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> _tryLegacyLocationFetch(String userId, String? email) async {
    try {
      QuerySnapshot snap = await _firestore
          .collection('locations')
          .where('assignedUserId', isEqualTo: userId)
          .get();
      if (snap.docs.isNotEmpty) {
        _assignedLocation = LocationModel.fromFirestore(snap.docs.first);
      } else if (email != null) {
        QuerySnapshot emailSnap = await _firestore
            .collection('locations')
            .where('assignedEmail', isEqualTo: email)
            .get();
        _assignedLocation = emailSnap.docs.isNotEmpty
            ? LocationModel.fromFirestore(emailSnap.docs.first)
            : null;
      } else {
        _assignedLocation = null;
      }
    } catch (e) {
      _assignedLocation = null;
    }
    _isLoading = false;
    notifyListeners();
  }

  void stopListening() {
    _locationSub?.cancel();
    _locationSub = null;
    _currentUserId = null;
    _assignedLocation = null;
  }

  @override
  void dispose() {
    _locationSub?.cancel();
    super.dispose();
  }
}
