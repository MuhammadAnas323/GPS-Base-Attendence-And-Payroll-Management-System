import 'package:cloud_firestore/cloud_firestore.dart';

class ShiftModel {
  final String id;
  final String name;
  final String startTime;
  final String endTime;
  final int graceMinutes;
  final List<String> assignedUserIds;

  ShiftModel({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.graceMinutes,
    this.assignedUserIds = const [],
  });

  factory ShiftModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return ShiftModel(
      id: doc.id,
      name: data['name'] ?? '',
      startTime: data['startTime'] ?? '',
      endTime: data['endTime'] ?? '',
      graceMinutes: data['graceMinutes'] ?? 0,
      assignedUserIds: List<String>.from(data['assignedUserIds'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'startTime': startTime,
      'endTime': endTime,
      'graceMinutes': graceMinutes,
      'assignedUserIds': assignedUserIds,
    };
  }
}
