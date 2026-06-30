import 'package:flutter/material.dart';
import '../models/employee_model.dart';
import '../services/firestore_service.dart';
import '../models/location_model.dart';
import '../models/shift_model.dart';
import '../models/salary_config_model.dart';
import '../models/leave_request_model.dart';

class EmployeeProvider extends ChangeNotifier {
  final FirestoreService _service = FirestoreService();

  List<EmployeeModel> _employees = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';

  List<EmployeeModel> get employees {
    if (_searchQuery.isEmpty) return _employees;
    return _employees.where((e) =>
      e.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
      e.email.toLowerCase().contains(_searchQuery.toLowerCase()) ||
      e.department.toLowerCase().contains(_searchQuery.toLowerCase())
    ).toList();
  }

  int get totalCount => _employees.length;
  int get activeCount => _employees.where((e) => e.isActive).length;
  int get inactiveCount => _employees.where((e) => !e.isActive).length;

  bool get isLoading => _isLoading;
  String? get error => _error;

  EmployeeProvider() {
    _listenToEmployees();
  }

  void _listenToEmployees() {
    _isLoading = true;
    _error = null;
    notifyListeners();

    _service.getEmployees().listen(
      (data) {
        _employees = data;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (e) {
        _error = 'Failed to load employees: $e';
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> toggleEmployeeStatus(String id, bool currentStatus) async {
    try {
      await _service.toggleEmployeeStatus(id, !currentStatus);
    } catch (e) {
      _error = 'Failed to update status: $e';
      notifyListeners();
    }
  }

  Future<void> updateEmployee(EmployeeModel employee) async {
    try {
      await _service.updateEmployee(employee);
    } catch (e) {
      _error = 'Failed to update employee: $e';
      notifyListeners();
    }
  }

  Future<void> deleteEmployee(String id) async {
    try {
      await _service.deleteEmployee(id);
    } catch (e) {
      _error = 'Failed to delete employee: $e';
      notifyListeners();
    }
  }

  Future<void> addEmployee(EmployeeModel employee) async {
    try {
      await _service.addEmployee(employee);
    } catch (e) {
      _error = 'Failed to add employee: $e';
      notifyListeners();
    }
  }

  Future<void> saveInitialSalary(String userId, double amount) async {
    try {
      final config = SalaryConfigModel(
        userId: userId,
        basicSalary: amount,
        overtimeRate: 0,
        deductionPerAbsent: 0,
        bonus: 0,
      );
      await _service.saveSalaryConfig(config);
    } catch (_) {}
  }

  Future<void> uploadEmployeePhoto(String userId, dynamic file, String fileName) async {
    try {
      // Get current employee to check for old photo path
      final index = _employees.indexWhere((e) => e.id == userId);
      if (index != -1) {
        final oldPath = _employees[index].photoPath;
        if (oldPath != null && oldPath.isNotEmpty) {
          await _service.deleteEmployeePhoto(oldPath);
        }
      }

      final result = await _service.uploadEmployeePhoto(userId, file, fileName);
      final url = result['url']!;
      final path = result['path']!;

      if (index != -1) {
        final updated = _employees[index].copyWith(photoUrl: url, photoPath: path);
        await _service.updateEmployee(updated);
      }
    } catch (e) {
      _error = 'Failed to upload photo: $e';
      notifyListeners();
      rethrow;
    }
  }
}
