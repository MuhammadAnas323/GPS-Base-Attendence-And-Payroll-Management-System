import 'package:cloud_firestore/cloud_firestore.dart';

class LocationModel {
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final List<String> assignedUserIds;
  final double radius; // In meters
  final DateTime? createdAt;

  LocationModel({
    required this.id,
    required this.name,
    this.address = '',
    required this.latitude,
    required this.longitude,
    required this.radius,
    required this.assignedUserIds,
    this.createdAt,
  });

  factory LocationModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return LocationModel(
      id: doc.id,
      name: data['name'] ?? '',
      address: data['address'] ?? '',
      latitude: (data['assigned_latitude'] ?? data['latitude'] ?? 0.0).toDouble(),
      longitude: (data['assigned_longitude'] ?? data['longitude'] ?? 0.0).toDouble(),
      radius: (data['radius'] as num?)?.toDouble() ?? 50.0,
      assignedUserIds: List<String>.from(data['assignedUserIds'] ?? []),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
    );
  }
}
