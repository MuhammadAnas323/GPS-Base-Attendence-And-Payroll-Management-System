import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/leave_model.dart';

class LeaveProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<LeaveModel> _leaves = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<LeaveModel> get leaves => _leaves;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchLeaves(String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      QuerySnapshot snap = await _firestore
          .collection('Employees')
          .doc(userId)
          .collection('Leaves')
          .get();
      _leaves = snap.docs.map((d) => LeaveModel.fromFirestore(d)).toList();
      _leaves.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> applyLeave({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      LeaveModel leave = LeaveModel(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
        reason: reason,
        status: 'Pending',
        appliedAt: DateTime.now(),
      );
      await _firestore
          .collection('Employees')
          .doc(userId)
          .collection('Leaves')
          .add(leave.toMap());
      await fetchLeaves(userId);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update a pending leave request (only Pending leaves should be editable).
  Future<bool> updateLeave(
    String userId,
    String leaveId, {
    DateTime? startDate,
    DateTime? endDate,
    String? reason,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final Map<String, dynamic> data = {};
      if (startDate != null) data['startDate'] = Timestamp.fromDate(startDate);
      if (endDate != null) data['endDate'] = Timestamp.fromDate(endDate);
      if (reason != null && reason.isNotEmpty) data['reason'] = reason;

      if (data.isNotEmpty) {
        await _firestore
            .collection('Employees')
            .doc(userId)
            .collection('Leaves')
            .doc(leaveId)
            .update(data);
        await fetchLeaves(userId);
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      debugPrint('Error updating leave: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Delete/cancel a pending leave request.
  Future<bool> deleteLeave(String userId, String leaveId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _firestore
          .collection('Employees')
          .doc(userId)
          .collection('Leaves')
          .doc(leaveId)
          .delete();
      await fetchLeaves(userId);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      debugPrint('Error deleting leave: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
