import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceModel {
  final String? id;
  final String userId;
  final DateTime date;
  final DateTime? clockIn;
  final DateTime? clockOut;
  final double totalHours;
  final double? latitude;
  final double? longitude;
  final String? locationName;
  final double? targetLatitude;
  final double? targetLongitude;
  final double? radius;
  final String status; // Active, Completed, Auto Clocked Out, Not Started
  final String? autoClockOutReason;
  final String? shiftStartTime;
  final String? shiftEndTime;
  final int overtimeDuration; // in minutes
  final double totalWorkedHours;
  final double dailyOvertime;
  final double dailyWorkingHours;

  AttendanceModel({
    this.id,
    required this.userId,
    required this.date,
    this.clockIn,
    this.clockOut,
    this.totalHours = 0.0,
    this.latitude,
    this.longitude,
    this.locationName,
    this.targetLatitude,
    this.targetLongitude,
    this.radius,
    required this.status,
    this.autoClockOutReason,
    this.shiftStartTime,
    this.shiftEndTime,
    this.overtimeDuration = 0,
    this.totalWorkedHours = 0.0,
    this.dailyOvertime = 0.0,
    this.dailyWorkingHours = 0.0,
  });

  factory AttendanceModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return AttendanceModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      date: (data['date'] as Timestamp).toDate(),
      clockIn: (data['clockIn'] as Timestamp?)?.toDate(),
      clockOut: (data['clockOut'] as Timestamp?)?.toDate(),
      totalHours: (data['totalHours'] as num?)?.toDouble() ?? 0.0,
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      locationName: data['locationName'],
      targetLatitude: (data['targetLatitude'] as num?)?.toDouble(),
      targetLongitude: (data['targetLongitude'] as num?)?.toDouble(),
      radius: (data['radius'] as num?)?.toDouble(),
      status: data['status'] ?? 'Not Started',
      autoClockOutReason: data['autoClockOutReason'],
      shiftStartTime: data['shiftStartTime'],
      shiftEndTime: data['shiftEndTime'],
      overtimeDuration: data['overtimeDuration'] ?? 0,
      totalWorkedHours: (data['totalWorkedHours'] as num?)?.toDouble() ?? 0.0,
      dailyOvertime: (data['dailyOvertime'] as num?)?.toDouble() ?? 0.0,
      dailyWorkingHours: (data['dailyWorkingHours'] as num?)?.toDouble() ?? 0.0,
    );
  }
 
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'date': Timestamp.fromDate(date),
      'clockIn': clockIn != null ? Timestamp.fromDate(clockIn!) : null,
      'clockOut': clockOut != null ? Timestamp.fromDate(clockOut!) : null,
      'totalHours': totalHours,
      'latitude': latitude,
      'longitude': longitude,
      'locationName': locationName,
      'targetLatitude': targetLatitude,
      'targetLongitude': targetLongitude,
      'radius': radius,
      'status': status,
      'autoClockOutReason': autoClockOutReason,
      'shiftStartTime': shiftStartTime,
      'shiftEndTime': shiftEndTime,
      'overtimeDuration': overtimeDuration,
      'totalWorkedHours': totalWorkedHours,
      'dailyOvertime': dailyOvertime,
      'dailyWorkingHours': dailyWorkingHours,
    };
  }
}
