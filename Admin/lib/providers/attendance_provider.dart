import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/attendance_model.dart';
import '../services/firestore_service.dart';

class AttendanceProvider extends ChangeNotifier {
  final FirestoreService _service = FirestoreService();

  List<AttendanceModel> _todayAttendance = [];
  List<AttendanceModel> _allAttendance = [];
  bool _isLoading = false;
  String? _error;

  List<AttendanceModel> get todayAttendance => _todayAttendance;
  List<AttendanceModel> get allAttendance => _allAttendance;
  bool get isLoading => _isLoading;
  String? get error => _error;

  int get presentCount => _todayAttendance
      .where((a) => a.clockIn != null)
      .map((a) => a.employeeId)
      .toSet()
      .length;

  int get lateCount => _todayAttendance
      .where((a) => a.status.toLowerCase() == 'late')
      .map((a) => a.employeeId)
      .toSet()
      .length;
  
  // Note: Absent calculation requires total employees and leaves, 
  // which will be handled in the UI or by passing dependencies.
  int get todayOnLeaveCount => _todayAttendance
      .where((a) => a.status.toLowerCase() == 'on_leave' || a.status.toLowerCase() == 'leave')
      .map((a) => a.employeeId)
      .toSet()
      .length;

  AttendanceProvider() {
    _listenToTodayAttendance();
    _listenToAllAttendance();
  }

  void _listenToTodayAttendance() {
    _service.getTodayAttendance().listen(
      (data) {
        debugPrint('DEBUG: Today Attendance records: ${data.length}');
        for (var a in data) {
          debugPrint('DEBUG: Record ID: ${a.id}, Employee ID: ${a.employeeId}, Status: ${a.status}');
        }
        _todayAttendance = data;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('DEBUG ERROR: Today Attendance failed: $e');
        _error = 'Failed to load today\'s attendance: $e';
        notifyListeners();
      },
    );
  }

  void _listenToAllAttendance() {
    _isLoading = true;
    _service.getAttendanceStream().listen(
      (data) {
        debugPrint('DEBUG: All Attendance records: ${data.length}');
        _allAttendance = data..sort((a, b) => b.date.compareTo(a.date));
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('DEBUG ERROR: All Attendance failed: $e');
        _error = 'Failed to load attendance history: $e';
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  Map<String, WeeklyAttendanceData> getWeeklyTrend(int totalEmployees) {
    if (totalEmployees == 0) return {};
    
    final Map<String, WeeklyAttendanceData> trend = {};
    final now = DateTime.now();
    
    // Check if we have any attendance data at all
    if (_allAttendance.isEmpty) return {};

    bool hasAnyData = false;

    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dateStr = DateFormat('yyyy-MM-dd').format(date);
      
      // Get unique employees present on this day
      final presentOnDay = _allAttendance.where((a) {
        final attendanceDateStr = DateFormat('yyyy-MM-dd').format(a.date);
        return attendanceDateStr == dateStr && 
               (a.status.toLowerCase() == 'present' || a.status.toLowerCase() == 'late');
      }).map((a) => a.employeeId).toSet().length;

      if (presentOnDay > 0) hasAnyData = true;

      final percentage = (presentOnDay / totalEmployees) * 100;
      final dayName = DateFormat('E').format(date);
      trend[dayName] = WeeklyAttendanceData(
        presentCount: presentOnDay,
        totalCount: totalEmployees,
        percentage: percentage,
      );
    }

    return hasAnyData ? trend : {};
  }

  Map<String, int> getMonthlyTrend() {
    final Map<String, int> trend = {};
    final now = DateTime.now();
    for (int i = 5; i >= 0; i--) {
      final monthDate = DateTime(now.year, now.month - i, 1);
      final monthStr = DateFormat('MMM').format(monthDate);
      final yearMonthPrefix = DateFormat('yyyy-MM').format(monthDate);
      
      final count = _allAttendance.where((a) {
        final attendanceMonthStr = DateFormat('yyyy-MM').format(a.date);
        return attendanceMonthStr == yearMonthPrefix && 
               (a.status.toLowerCase() == 'present' || a.status.toLowerCase() == 'late');
      }).length;
      trend[monthStr] = count;
    }
    return trend;
  }
}

class WeeklyAttendanceData {
  final int presentCount;
  final int totalCount;
  final double percentage;

  WeeklyAttendanceData({
    required this.presentCount,
    required this.totalCount,
    required this.percentage,
  });
}
