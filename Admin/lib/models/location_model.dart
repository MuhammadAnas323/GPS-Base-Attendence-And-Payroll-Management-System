import 'package:cloud_firestore/cloud_firestore.dart';

class LocationModel {
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double radius; // in meters
  final bool isActive;
  final List<String> assignedUserIds;
  final String? specificPersonId;

  LocationModel({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.radius,
    required this.isActive,
    this.assignedUserIds = const [],
    this.specificPersonId,
  });

  factory LocationModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return LocationModel(
      id: doc.id,
      name: data['name'] ?? '',
      address: data['address'] ?? '',
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
      radius: (data['radius'] as num?)?.toDouble() ?? 100.0,
      isActive: data['isActive'] ?? true,
      assignedUserIds: List<String>.from(data['assignedUserIds'] ?? []),
      specificPersonId: data['specificPersonId'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'radius': radius,
      'isActive': isActive,
      'assignedUserIds': assignedUserIds,
      'specificPersonId': specificPersonId,
    };
  }
}
