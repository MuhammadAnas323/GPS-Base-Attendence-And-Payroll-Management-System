import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import '../models/attendance_model.dart';
import '../models/location_model.dart';
import '../services/location_service.dart';

class AttendanceProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final LocationService _locationService = LocationService();

  AttendanceModel? _todayAttendance;
  List<AttendanceModel> _history = [];
  bool _isLoading = false;
  bool _isClockedIn = false;
  String? _errorMessage;
  Position? _currentPosition;

  AttendanceModel? get todayAttendance => _todayAttendance;
  List<AttendanceModel> get history => _history;
  bool get isLoading => _isLoading;
  bool get isClockedIn => _isClockedIn;
  String? get errorMessage => _errorMessage;
  Position? get currentPosition => _currentPosition;

  StreamSubscription<QuerySnapshot>? _todaySub;
  StreamSubscription<QuerySnapshot>? _historySub;
  String? _currentUserId;

  /// Start listening to today's attendance in real-time
  void listenToTodayAttendance(String userId) {
    if (_currentUserId == userId && _todaySub != null) return;

    final String todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final DateTime todayDate = DateTime.parse(todayStr);

    _todaySub?.cancel();
    _todaySub = _firestore
        .collection('Attendance')
        .where('userId', isEqualTo: userId)
        .where('date', isEqualTo: Timestamp.fromDate(todayDate))
        .snapshots()
        .listen((snap) {
      if (snap.docs.isNotEmpty) {
        List<AttendanceModel> sessions =
            snap.docs.map((d) => AttendanceModel.fromFirestore(d)).toList();
        sessions.sort((a, b) {
          if (a.clockIn == null || b.clockIn == null) return 0;
          return b.clockIn!.compareTo(a.clockIn!);
        });
        _todayAttendance = sessions.first;
        // Sync isClockedIn from server data (for app restarts)
        _isClockedIn = _todayAttendance!.clockIn != null &&
            _todayAttendance!.clockOut == null;
      } else {
        _todayAttendance = null;
        _isClockedIn = false;
      }
      notifyListeners();
    }, onError: (e) {
      debugPrint('Today attendance stream error: $e');
    });
  }

  /// Start listening to full attendance history in real-time
  void listenToHistory(String userId) {
    if (_currentUserId == userId && _historySub != null) return;
    _currentUserId = userId;

    _isLoading = true;
    notifyListeners();

    _historySub?.cancel();
    _historySub = _firestore
        .collection('Attendance')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .listen((snap) {
      _history = snap.docs.map((d) => AttendanceModel.fromFirestore(d)).toList();
      _history.sort((a, b) {
        int dc = b.date.compareTo(a.date);
        if (dc != 0) return dc;
        if (a.clockIn == null || b.clockIn == null) return 0;
        return b.clockIn!.compareTo(a.clockIn!);
      });
      _isLoading = false;
      notifyListeners();
    }, onError: (e) {
      debugPrint('Attendance history stream error: $e');
      _isLoading = false;
      notifyListeners();
    });
  }

  StreamSubscription<Position>? _positionSub;

  Future<void> updateCurrentPosition() async {
    bool hasPermission = await _locationService.checkPermissions();
    if (hasPermission) {
      _currentPosition = await _locationService.getCurrentLocation();
      notifyListeners();
    }
  }

  DateTime? _parseTimeToDateTime(String timeStr) {
    try {
      DateTime now = DateTime.now();
      String cleanTime = timeStr.trim().toUpperCase();
      
      // Try hh:mm a (12-hour with AM/PM) - Check this first to avoid partial 24h match
      if (cleanTime.contains('AM') || cleanTime.contains('PM')) {
        try {
          // Try hh:mm a
          DateFormat format12 = DateFormat("hh:mm a");
          DateTime parsed = format12.parseStrict(cleanTime);
          return DateTime(now.year, now.month, now.day, parsed.hour, parsed.minute);
        } catch (_) {}

        try {
          // Try h:mm a
          DateFormat format12Small = DateFormat("h:mm a");
          DateTime parsed = format12Small.parseStrict(cleanTime);
          return DateTime(now.year, now.month, now.day, parsed.hour, parsed.minute);
        } catch (_) {}
      }

      // Try HH:mm (24-hour)
      try {
        DateFormat format24 = DateFormat("HH:mm");
        DateTime parsed = format24.parseStrict(cleanTime.replaceAll(RegExp(r'[A-Z\s]'), ''));
        return DateTime(now.year, now.month, now.day, parsed.hour, parsed.minute);
      } catch (_) {}

      // Fallback: If still failing, try a very loose parse as last resort
      try {
        DateFormat loose12 = DateFormat("hh:mm a");
        DateTime parsed = loose12.parse(cleanTime);
        return DateTime(now.year, now.month, now.day, parsed.hour, parsed.minute);
      } catch (_) {}

      return null;
    } catch (e) {
      debugPrint('Error parsing time string "$timeStr": $e');
      return null;
    }
  }

  bool isClockInAvailable(String? shiftStartTime, String? shiftEndTime) {
    if (shiftStartTime == null || shiftEndTime == null) {
      debugPrint('ATT_DEBUG: ClockIn NOT available - missing shift times (Start: $shiftStartTime, End: $shiftEndTime)');
      return false;
    }

    DateTime? shiftStart = _parseTimeToDateTime(shiftStartTime);
    DateTime? shiftEnd = _parseTimeToDateTime(shiftEndTime);

    if (shiftStart == null || shiftEnd == null) {
      debugPrint('ATT_DEBUG: ClockIn NOT available - parsing failed');
      return false;
    }

    DateTime now = DateTime.now();
    debugPrint('ATT_DEBUG: Current Time: $now');
    debugPrint('ATT_DEBUG: Shift Start: $shiftStart');
    debugPrint('ATT_DEBUG: Shift End: $shiftEnd');

    // Handle shift crossing midnight (e.g., 22:00 to 06:00)
    // If shiftEnd is before shiftStart, it definitely crosses midnight.
    if (shiftEnd.isBefore(shiftStart)) {
      shiftEnd = shiftEnd.add(const Duration(days: 1));
    }

    // Availability Window 1: Current Day
    DateTime allowedStart = shiftStart.subtract(const Duration(minutes: 30));
    bool availableToday = now.isAfter(allowedStart) && now.isBefore(shiftEnd);
    debugPrint('ATT_DEBUG: Checked window [$allowedStart to $shiftEnd] -> $availableToday');

    if (availableToday) return true;

    // Availability Window 2: Handle "Next Day" logic if user is clocking in for a shift that started YESTERDAY
    // This is useful for night shifts where 30 mins before 00:30 is 23:55 yesterday.
    DateTime prevShiftStart = shiftStart.subtract(const Duration(days: 1));
    DateTime prevShiftEnd = shiftEnd.subtract(const Duration(days: 1));
    DateTime prevAllowedStart = prevShiftStart.subtract(const Duration(minutes: 30));
    
    bool availablePrev = now.isAfter(prevAllowedStart) && now.isBefore(prevShiftEnd);
    debugPrint('ATT_DEBUG: Checked prev window [$prevAllowedStart to $prevShiftEnd] -> $availablePrev');

    return availablePrev;
  }

  Future<bool> handleClockIn({
    required String userId,
    LocationModel? targetLocation,
    String? shiftStartTime,
    String? shiftEndTime,
    int gracePeriod = 0,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (targetLocation == null) {
        throw 'No location assigned. Please contact admin.';
      }

      if (_todayAttendance != null && _todayAttendance!.clockOut == null) {
        throw 'You are already clocked in.';
      }

      // Check shift window
      DateTime now = DateTime.now();
      DateTime? shiftStart = _parseTimeToDateTime(shiftStartTime!);
      DateTime? shiftEnd = _parseTimeToDateTime(shiftEndTime!);
      
      if (shiftStart != null && now.isBefore(shiftStart.subtract(const Duration(minutes: 30)))) {
        throw 'TIMING_EARLY:Clock-in will be available 30 minutes before your shift.';
      }

      if (!isClockInAvailable(shiftStartTime, shiftEndTime)) {
        // If shift ended, this might be overtime
        if (shiftEnd != null && now.isAfter(shiftEnd)) {
          throw 'OVERTIME_REQUIRED:Shift has ended. Would you like to work overtime?';
        }
        throw 'Clock-in is available from 30 minutes before shift start until shift end.';
      }

      bool hasPermission = await _locationService.checkPermissions();
      if (!hasPermission) throw 'Location permissions are required.';

      _currentPosition = await _locationService.getCurrentLocation();
      bool isMock = await _locationService.isMockLocation(position: _currentPosition);
      if (isMock) throw 'Fake GPS detected. Please turn off mock location.';

      bool withinRadius = _locationService.isWithinRadius(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        targetLocation.latitude,
        targetLocation.longitude,
        targetLocation.radius,
      );
      if (!withinRadius) throw 'You are outside the assigned work area.';

      String status = 'Present';
      if (shiftStartTime != null) {
        DateTime? shiftDateTime = _parseTimeToDateTime(shiftStartTime);

        if (shiftDateTime != null) {
          DateTime now = DateTime.now();
          // Present if user clocks in at any point during shift (as per new rule)
          // The old logic marked late after 30 mins. 
          // New Rule: "If user clocks in at least once in a day: Mark as Present"
          status = 'Present';
        }
      }

      await _firestore.collection('Attendance').add({
        'userId': userId,
        'date': Timestamp.fromDate(DateTime.parse(DateFormat('yyyy-MM-dd').format(DateTime.now()))),
        'clockIn': FieldValue.serverTimestamp(),
        'latitude': _currentPosition!.latitude,
        'longitude': _currentPosition!.longitude,
        'locationName': targetLocation.name,
        'targetLatitude': targetLocation.latitude,
        'targetLongitude': targetLocation.longitude,
        'radius': targetLocation.radius,
        'status': status,
        'shiftStartTime': shiftStartTime,
        'shiftEndTime': shiftEndTime,
        'totalHours': 0.0,
        'overtimeDuration': 0,
        'totalWorkedHours': 0.0,
        'dailyOvertime': 0.0,
        'dailyWorkingHours': 0.0,
      });

      _startGeofenceMonitoring(userId, targetLocation, shiftEndTime);

      _isClockedIn = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void _startGeofenceMonitoring(String userId, LocationModel target, String? shiftEndTime) {
    _positionSub?.cancel();
    
    // Timer to check for shift end periodically
    Timer.periodic(const Duration(minutes: 1), (timer) {
      if (!_isClockedIn) {
        timer.cancel();
        return;
      }
      
      if (shiftEndTime != null) {
        DateTime? end = _parseTimeToDateTime(shiftEndTime);
        if (end != null && DateTime.now().isAfter(end)) {
          debugPrint('SHIFT_MONITOR: Shift ended. Auto clocking out.');
          handleClockOut(
            userId: userId,
            status: 'Completed',
            reason: 'Shift End Reached',
          );
          timer.cancel();
        }
      }
    });

    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((position) {
      _currentPosition = position;
      bool withinRadius = _locationService.isWithinRadius(
        position.latitude,
        position.longitude,
        target.latitude,
        target.longitude,
        target.radius,
      );

      if (!withinRadius && _isClockedIn) {
        debugPrint('GEOFENCE: User left area. Auto clocking out.');
        handleClockOut(
          userId: userId,
          status: 'Auto Clocked Out',
          reason: 'Out of Location Range',
        );
      }
    });
  }

  Future<bool> handleClockOut({
    required String userId,
    String status = 'Completed',
    String? reason,
    int overtimeMinutes = 0,
  }) async {
    if (_todayAttendance == null || _todayAttendance!.id == null) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final docRef = _firestore.collection('Attendance').doc(_todayAttendance!.id!);
      final doc = await docRef.get();
      
      if (!doc.exists) throw 'Attendance record not found.';
      
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      Timestamp? clockInTimestamp = data['clockIn'] as Timestamp?;
      if (clockInTimestamp == null) throw 'No valid clock-in found.';

      DateTime clockInTime = clockInTimestamp.toDate();
      DateTime now = DateTime.now();
      
      // Calculate total session hours
      double workHours = now.difference(clockInTime).inMinutes / 60.0;
      
      // For a single session, we'll store its hours. 
      // The aggregate daily hours will be calculated in the UI or by a provider helper.
      // However, the user wants "Total Working Hours" and "Overtime per day".
      
      // If this is a regular shift entry (not a separately saved overtime entry)
      // We assume 8h is the standard.
      double sessionOvertime = 0.0;
      double sessionWorkingHours = workHours;
      
      if (workHours > 8.0) {
        sessionOvertime = workHours - 8.0;
        sessionWorkingHours = 8.0;
      }

      await docRef.update({
        'clockOut': FieldValue.serverTimestamp(),
        'totalHours': double.parse(workHours.toStringAsFixed(2)),
        'totalWorkedHours': double.parse(workHours.toStringAsFixed(2)),
        'dailyWorkingHours': double.parse(sessionWorkingHours.toStringAsFixed(2)),
        'dailyOvertime': double.parse((sessionOvertime + (overtimeMinutes / 60.0)).toStringAsFixed(2)),
        'overtimeDuration': overtimeMinutes,
        'status': status,
        'autoClockOutReason': reason,
      });

      _positionSub?.cancel();
      _isClockedIn = false;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> submitOvertime({
    required String userId,
    required double hours,
    required double minutes,
    LocationModel? targetLocation,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      double totalOvertimeHours = hours + (minutes / 60.0);
      
      await _firestore.collection('Attendance').add({
        'userId': userId,
        'date': Timestamp.fromDate(DateTime.parse(DateFormat('yyyy-MM-dd').format(DateTime.now()))),
        'clockIn': FieldValue.serverTimestamp(),
        'clockOut': FieldValue.serverTimestamp(),
        'totalHours': 0.0,
        'totalWorkedHours': 0.0,
        'dailyWorkingHours': 0.0,
        'dailyOvertime': double.parse(totalOvertimeHours.toStringAsFixed(2)),
        'overtimeDuration': (hours * 60 + minutes).toInt(),
        'status': 'Overtime',
        'locationName': targetLocation?.name ?? 'Assigned Location',
      });
      
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void stopListening() {
    _todaySub?.cancel();
    _historySub?.cancel();
    _todaySub = null;
    _historySub = null;
    _currentUserId = null;
    _todayAttendance = null;
    _history = [];
    _isClockedIn = false;
  }

  @override
  void dispose() {
    _todaySub?.cancel();
    _historySub?.cancel();
    super.dispose();
  }
}
