import 'package:flutter/material.dart';
import '../models/location_model.dart';
import '../services/firestore_service.dart';

class LocationProvider extends ChangeNotifier {
  final FirestoreService _service = FirestoreService();

  List<LocationModel> _locations = [];
  bool _isLoading = true;
  String? _error;

  List<LocationModel> get locations => _locations;
  bool get isLoading => _isLoading;
  String? get error => _error;

  LocationProvider() {
    _listenToLocations();
  }

  void _listenToLocations() {
    _isLoading = true;
    _error = null;
    notifyListeners();

    _service.getLocations().listen(
      (data) {
        _locations = data;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (e) {
        _error = 'Failed to load locations: $e';
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  Future<void> addLocation(LocationModel location) async {
    try {
      await _service.addLocation(location);
    } catch (e) {
      _error = 'Failed to add location: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateLocation(LocationModel location) async {
    try {
      await _service.updateLocation(location);
    } catch (e) {
      _error = 'Failed to update location: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteLocation(String id) async {
    try {
      await _service.deleteLocation(id);
    } catch (e) {
      _error = 'Failed to delete location: $e';
      notifyListeners();
      rethrow;
    }
  }

  Stream<List<LocationModel>> getLocations() {
    return _service.getLocations();
  }

  // ── Per-user location methods (subcollection) ──────────────────────────────
  Stream<List<LocationModel>> getUserLocations(String userId) {
    return _service.getUserLocations(userId);
  }

  Future<void> addUserLocation(String userId, LocationModel location) async {
    try {
      await _service.addUserLocation(userId, location);
    } catch (e) {
      _error = 'Failed to add user location: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateUserLocation(String userId, LocationModel location) async {
    try {
      await _service.updateUserLocation(userId, location);
    } catch (e) {
      _error = 'Failed to update user location: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteUserLocation(String userId, String locationId) async {
    try {
      await _service.deleteUserLocation(userId, locationId);
    } catch (e) {
      _error = 'Failed to delete user location: $e';
      notifyListeners();
      rethrow;
    }
  }
}
