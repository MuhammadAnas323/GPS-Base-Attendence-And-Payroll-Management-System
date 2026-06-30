import 'package:flutter/material.dart';
import '../models/leave_request_model.dart';
import '../services/firestore_service.dart';

class LeaveProvider extends ChangeNotifier {
  final FirestoreService _service = FirestoreService();

  List<LeaveRequestModel> _leaves = [];
  bool _isLoading = true;
  String? _error;

  List<LeaveRequestModel> get leaves => _leaves;
  List<LeaveRequestModel> get pendingLeaves => _leaves.where((l) => l.status.toLowerCase() == 'pending').toList();
  List<LeaveRequestModel> get approvedLeaves => _leaves.where((l) => l.status.toLowerCase() == 'approved').toList();
  List<LeaveRequestModel> get rejectedLeaves => _leaves.where((l) => l.status.toLowerCase() == 'rejected').toList();

  bool get isLoading => _isLoading;
  String? get error => _error;

  LeaveProvider() {
    _listenToLeaves();
  }

  void _listenToLeaves() {
    _isLoading = true;
    _service.getAllLeaveRequests().listen(
      (data) {
        _leaves = data;
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _error = 'Failed to load leaves: $e';
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  Future<void> updateLeaveStatus(String employeeId, String leaveId, String status) async {
    try {
      await _service.updateLeaveStatus(employeeId, leaveId, status);
      // Local state update isn't strictly necessary due to snapshot listener, 
      // but good for immediate feedback if needed.
    } catch (e) {
      _error = 'Failed to update leave status: $e';
      notifyListeners();
      rethrow;
    }
  }
}
