import 'package:flutter/material.dart';

class NavigationProvider extends ChangeNotifier {
  int _selectedIndex = 0;
  String _attendanceFilter = 'All';

  int get selectedIndex => _selectedIndex;
  String get attendanceFilter => _attendanceFilter;

  void setSelectedIndex(int index) {
    _selectedIndex = index;
    notifyListeners();
  }

  void setAttendanceFilter(String filter) {
    _attendanceFilter = filter;
    notifyListeners();
  }

  void navigateToAttendance({String filter = 'All'}) {
    _selectedIndex = 3; // Index of AttendanceScreen in MainLayout
    _attendanceFilter = filter;
    notifyListeners();
  }

  void navigateTo(int index) {
    _selectedIndex = index;
    notifyListeners();
  }
}
