import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/attendance_model.dart';
import 'package:intl/intl.dart';

class AttendanceService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Get the latest attendance session for today (to check if user is currently clocked in)
  Future<AttendanceModel?> getTodayAttendance(String userId) async {
    String todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    QuerySnapshot query = await _firestore
        .collection('Attendance')
        .where('userId', isEqualTo: userId)
        .where('date', isEqualTo: Timestamp.fromDate(DateTime.parse(todayStr)))
        .get();

    if (query.docs.isNotEmpty) {
      List<AttendanceModel> sessions = query.docs
          .map((doc) => AttendanceModel.fromFirestore(doc))
          .toList();
      
      // Sort by clockIn descending in-memory
      sessions.sort((a, b) {
        if (a.clockIn == null || b.clockIn == null) return 0;
        return b.clockIn!.compareTo(a.clockIn!);
      });
      
      return sessions.first;
    }
    return null;
  }

  /// Clock In
  Future<void> clockIn({
    required String userId,
    required double lat,
    required double lng,
    required String locationName,
    required double? targetLat,
    required double? targetLng,
    required double? radius,
  }) async {
    String todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    await _firestore.collection('Attendance').add({
      'userId': userId,
      'date': Timestamp.fromDate(DateTime.parse(todayStr)),
      'clockIn': FieldValue.serverTimestamp(),
      'latitude': lat,
      'longitude': lng,
      'locationName': locationName,
      'targetLatitude': targetLat,
      'targetLongitude': targetLng,
      'radius': radius,
      'status': 'Active',
      'totalHours': 0.0,
    });
  }

  /// Clock Out
  Future<void> clockOut({
    required String attendanceId,
    required String status, // Completed or Auto Clocked Out
  }) async {
    DocumentReference docRef = _firestore.collection('Attendance').doc(attendanceId);
    DocumentSnapshot doc = await docRef.get();

    if (!doc.exists) {
      throw 'Attendance record not found.';
    }

    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    Timestamp? clockInTimestamp = data['clockIn'] as Timestamp?;

    if (clockInTimestamp == null) {
      throw 'No valid clock-in time found for this session.';
    }

    DateTime clockInTime = clockInTimestamp.toDate();
    DateTime now = DateTime.now();
    double hours = now.difference(clockInTime).inMinutes / 60.0;

    await docRef.update({
      'clockOut': FieldValue.serverTimestamp(),
      'totalHours': double.parse(hours.toStringAsFixed(2)),
      'status': status,
    });
  }

  /// Get attendance history for a user
  Stream<List<AttendanceModel>> getAttendanceHistory(String userId) {
    return _firestore
        .collection('Attendance')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          List<AttendanceModel> list = snapshot.docs
            .map((doc) => AttendanceModel.fromFirestore(doc))
            .toList();
          
          // Sort by date then clockIn descending in-memory
          list.sort((a, b) {
            int dateCompare = b.date.compareTo(a.date);
            if (dateCompare != 0) return dateCompare;
            if (a.clockIn == null || b.clockIn == null) return 0;
            return b.clockIn!.compareTo(a.clockIn!);
          });
          
          return list;
        });
  }
}
