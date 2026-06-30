import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class AttendanceModel {
  final String id;
  final String employeeId;
  final String employeeName;
  final DateTime? clockIn;
  final DateTime? clockOut;
  final String? clockInLocationId;
  final String? clockOutLocationId;
  final double? latitude;
  final double? longitude;
  final String? locationName;
  final String status; // present, late, absent, on_leave
  final DateTime date; // Store as DateTime, but stored in Firestore as Timestamp

  AttendanceModel({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    this.clockIn,
    this.clockOut,
    this.clockInLocationId,
    this.clockOutLocationId,
    this.latitude,
    this.longitude,
    this.locationName,
    required this.status,
    required this.date,
  });

  factory AttendanceModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    DateTime? dateParsed;
    Object? dateValue = data['date'];
    if (dateValue is Timestamp) {
      dateParsed = dateValue.toDate();
    } else if (dateValue is String) {
      dateParsed = DateTime.tryParse(dateValue);
    }
    dateParsed ??= DateTime.now();

    DateTime? parseDateTime(dynamic value) {
      if (value is Timestamp) return value.toDate();
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    debugPrint('DEBUG: Parsing Attendance ${doc.id}, userId: ${data['userId']}, dateValue type: ${dateValue.runtimeType}');

    return AttendanceModel(
      id: doc.id,
      employeeId: data['userId'] ?? data['employeeId'] ?? data['uId'] ?? data['uid'] ?? '',
      employeeName: data['employeeName'] ?? data['name'] ?? 'User ${doc.id.substring(0, 4)}',
      clockIn: parseDateTime(data['clockIn']),
      clockOut: parseDateTime(data['clockOut']),
      clockInLocationId: data['clockInLocationId'],
      clockOutLocationId: data['clockOutLocationId'],
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      locationName: data['locationName'],
      status: data['status'] ?? 'absent',
      date: dateParsed,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': employeeId,
      'employeeName': employeeName,
      'clockIn': clockIn != null ? Timestamp.fromDate(clockIn!) : null,
      'clockOut': clockOut != null ? Timestamp.fromDate(clockOut!) : null,
      'clockInLocationId': clockInLocationId,
      'clockOutLocationId': clockOutLocationId,
      'latitude': latitude,
      'longitude': longitude,
      'locationName': locationName,
      'status': status,
      'date': Timestamp.fromDate(date),
    };
  }
}
