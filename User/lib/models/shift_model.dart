import 'package:cloud_firestore/cloud_firestore.dart';

class ShiftModel {
  final String id;
  final String name;        // e.g., "Morning Shift"
  final String startTime;   // e.g., "09:00"
  final String endTime;     // e.g., "17:00"
  final int? gracePeriod;   // minutes allowed late
  final double? latitude;
  final double? longitude;

  final List<String> assignedUserIds;

  ShiftModel({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    this.gracePeriod,
    this.latitude,
    this.longitude,
    this.assignedUserIds = const [],
  });

  factory ShiftModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ShiftModel(
      id: doc.id,
      name: data['name'] ?? data['shiftName'] ?? 'Shift',
      startTime: data['startTime'] ?? data['shiftStart'] ?? data['start'] ?? '09:00',
      endTime: data['endTime'] ?? data['shiftEnd'] ?? data['end'] ?? '17:00',
      gracePeriod: data['gracePeriod'] != null
          ? (data['gracePeriod'] as num).toInt()
          : 0,
      latitude: data['latitude'] != null ? (data['latitude'] as num).toDouble() : null,
      longitude: data['longitude'] != null ? (data['longitude'] as num).toDouble() : null,
      assignedUserIds: data['assignedUserIds'] != null
          ? List<String>.from(data['assignedUserIds'])
          : [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'startTime': startTime,
      'endTime': endTime,
      'gracePeriod': gracePeriod,
      'latitude': latitude,
      'longitude': longitude,
      'assignedUserIds': assignedUserIds,
    };
  }
}
