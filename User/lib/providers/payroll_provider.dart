import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/payroll_model.dart';
import '../models/salary_config_model.dart';
import 'package:intl/intl.dart';

class PayrollProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<PayrollModel> _payrollHistory = [];
  PayrollModel? _currentMonthPayroll;
  bool _isLoading = false;

  List<PayrollModel> get payrollHistory => _payrollHistory;
  PayrollModel? get currentMonthPayroll => _currentMonthPayroll;
  bool get isLoading => _isLoading;

  StreamSubscription<QuerySnapshot>? _payrollSub;
  String? _currentUserId;

  void listenToPayroll(String userId) {
    if (_currentUserId == userId && _payrollSub != null) return;
    _currentUserId = userId;

    _isLoading = true;
    notifyListeners();

    final String currentMonth = DateFormat('MMMM yyyy').format(DateTime.now());

    _payrollSub?.cancel();
    _payrollSub = _firestore
        .collection('Employees')
        .doc(userId)
        .collection('Payroll')
        .snapshots()
        .listen((snap) {
      _payrollHistory = snap.docs
          .map((d) => PayrollModel.fromFirestore(d))
          .toList();
      _payrollHistory.sort((a, b) => b.month.compareTo(a.month));

      try {
        _currentMonthPayroll = _payrollHistory.firstWhere(
          (p) => p.month == currentMonth,
        );
      } catch (_) {
        _currentMonthPayroll =
            _payrollHistory.isNotEmpty ? _payrollHistory.first : null;
      }

      _isLoading = false;
      notifyListeners();
    }, onError: (e) {
      debugPrint('Payroll stream error: $e');
      _isLoading = false;
      notifyListeners();
    });
  }


  double _calculatedFinalSalary = 0.0;
  int _presentDays = 0;
  int _lateDays = 0;
  int _absentDays = 0;
  double _overtimeHours = 0.0;

  double get calculatedFinalSalary => _calculatedFinalSalary;
  int get presentDays => _presentDays;
  int get lateDays => _lateDays;
  int get absentDays => _absentDays;
  double get overtimeHours => _overtimeHours;

  /// Calculate payroll for the current month
  Future<void> calculateMonthlyPayroll(String userId, {SalaryConfigModel? config}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final now = DateTime.now();
      final firstDay = DateTime(now.year, now.month, 1);
      final lastDay = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

      // Fetch attendance for this user and filter by date in Dart to avoid index requirement
      QuerySnapshot attSnap = await _firestore
          .collection('Attendance')
          .where('userId', isEqualTo: userId)
          .get();

      final filteredDocs = attSnap.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final date = (data['date'] as Timestamp).toDate();
        return date.isAfter(firstDay.subtract(const Duration(seconds: 1))) && 
               date.isBefore(lastDay.add(const Duration(seconds: 1)));
      }).toList();

      _presentDays = 0;
      _lateDays = 0;
      _overtimeHours = 0.0;
      double missingHours = 0.0;
      
      // Group by unique day to avoid double counting sessions
      final Map<String, Map<String, dynamic>> dailyData = {};
      
      for (var doc in filteredDocs) {
        final data = doc.data() as Map<String, dynamic>;
        final date = (data['date'] as Timestamp).toDate();
        final dayKey = DateFormat('yyyy-MM-dd').format(date);
        
        final hours = (data['totalWorkedHours'] ?? 0.0) as num;
        final dailyOT = (data['dailyOvertime'] ?? 0.0) as num;
        final dailyWork = (data['dailyWorkingHours'] ?? 0.0) as num;
        final status = data['status'] ?? '';

        if (!dailyData.containsKey(dayKey)) {
          dailyData[dayKey] = {
            'dailyOT': 0.0,
            'dailyWork': 0.0,
            'isPresent': false,
            'isLate': false,
          };
        }

        dailyData[dayKey]!['dailyOT'] += dailyOT.toDouble();
        dailyData[dayKey]!['dailyWork'] += dailyWork.toDouble();
        
        if (status == 'Present' || status == 'Late' || status == 'Completed') {
          dailyData[dayKey]!['isPresent'] = true;
          if (status == 'Late') dailyData[dayKey]!['isLate'] = true;
        }
      }

      for (var day in dailyData.values) {
        final dailyOT = day['dailyOT'] as double;
        final dailyWork = day['dailyWork'] as double;
        
        _overtimeHours += dailyOT;
        
        // If working hours < 8, calculate missing hours
        if (dailyWork > 0 && dailyWork < 8.0) {
          missingHours += (8.0 - dailyWork);
        }
        
        if (day['isPresent']) {
          _presentDays++;
          if (day['isLate']) _lateDays++;
        }
      }

      final totalDaysInMonth = DateTime(now.year, now.month + 1, 0).day;
      final totalWorkDaysSoFar = now.day;
      _absentDays = totalWorkDaysSoFar - _presentDays;
      if (_absentDays < 0) _absentDays = 0;

      if (config != null) {
        final double basic = config.basicSalary.toDouble();
        final double perDaySalary = basic / 30.0;
        final double dedPerHour = config.deductionPerHour.toDouble();
        final double otPerHour = config.hourlyOvertimeSalary.toDouble();
        final double bonus = config.bonus.toDouble();
        
        // Total Salary = Base Salary - (Absent Days * Per Day Salary) - (Missing Hours * Deduction Per Hour) + (Total Overtime Hours * Hourly Overtime Salary) + Bonus
        _calculatedFinalSalary = basic - (_absentDays * perDaySalary) - (missingHours * dedPerHour) + (_overtimeHours * otPerHour) + bonus;
        
        if (_calculatedFinalSalary < 0) _calculatedFinalSalary = 0;
      } else {
        _calculatedFinalSalary = 0.0;
      }
      
    } catch (e) {
      debugPrint('Error calculating payroll: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void stopListening() {
    _payrollSub?.cancel();
    _payrollSub = null;
    _currentUserId = null;
    _payrollHistory = [];
    _currentMonthPayroll = null;
  }

  @override
  void dispose() {
    _payrollSub?.cancel();
    super.dispose();
  }
}
