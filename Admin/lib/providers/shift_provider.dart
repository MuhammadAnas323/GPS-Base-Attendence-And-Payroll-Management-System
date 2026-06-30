import 'package:flutter/material.dart';
import '../models/shift_model.dart';
import '../models/salary_config_model.dart';
import '../services/firestore_service.dart';

class ShiftProvider extends ChangeNotifier {
  final FirestoreService _service = FirestoreService();

  List<ShiftModel> _shifts = [];
  List<SalaryConfigModel> _salaryConfigs = [];
  bool _isLoading = true;
  String? _error;

  List<ShiftModel> get shifts => _shifts;
  List<SalaryConfigModel> get salaryConfigs => _salaryConfigs;
  bool get isLoading => _isLoading;
  String? get error => _error;

  ShiftProvider() {
    _listenToShifts();
    _listenToSalaryConfigs();
  }

  void _listenToShifts() {
    _service.getShifts().listen(
      (data) {
        _shifts = data;
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _error = 'Failed to load shifts: $e';
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void _listenToSalaryConfigs() {
    _service.getAllSalaryConfigs().listen(
      (data) {
        _salaryConfigs = data;
        notifyListeners();
      },
      onError: (e) {
        _error = 'Failed to load salary configs: $e';
        notifyListeners();
      },
    );
  }

  Future<void> addShift(ShiftModel shift) async {
    try {
      await _service.addShift(shift);
    } catch (e) {
      _error = 'Failed to add shift: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateShift(ShiftModel shift) async {
    try {
      await _service.updateShift(shift);
    } catch (e) {
      _error = 'Failed to update shift: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteShift(String id) async {
    try {
      await _service.deleteShift(id);
    } catch (e) {
      _error = 'Failed to delete shift: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> saveSalaryConfig(SalaryConfigModel config) async {
    try {
      await _service.saveSalaryConfig(config);
    } catch (e) {
      _error = 'Failed to save salary config: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteSalaryConfig(String userId) async {
    try {
      // Need to add deleteSalaryConfig to FirestoreService
      await _service.deleteSalaryConfig(userId);
    } catch (e) {
      _error = 'Failed to delete salary config: $e';
      notifyListeners();
      rethrow;
    }
  }
}
