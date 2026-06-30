import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String fullName;
  final String email;
  final String role;
  final String? deviceId;
  final String? assignedLocationId;
  final String? shiftId;           // ID pointing to shifts collection
  final String? shiftStart; // e.g., "09:00"
  final String? shiftEnd;   // e.g., "17:00"
  final DateTime? createdAt;
  final String? imageUrl;
  final String? imagePath;
  final double? latitude;
  final double? longitude;

  UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.role,
    this.deviceId,
    this.assignedLocationId,
    this.shiftId,
    this.shiftStart,
    this.shiftEnd,
    this.createdAt,
    this.imageUrl,
    this.imagePath,
    this.latitude,
    this.longitude,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      fullName: data['fullName'] ?? '',
      email: data['email'] ?? '',
      role: data['role'] ?? 'employee',
      deviceId: data['deviceId'],
      assignedLocationId: data['assignedLocationId'],
      shiftId: data['shiftId'],
      shiftStart: data['shiftStart'],
      shiftEnd: data['shiftEnd'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      imageUrl: data['imageUrl'],
      imagePath: data['imagePath'],
      latitude: data['latitude'] != null ? (data['latitude'] as num).toDouble() : null,
      longitude: data['longitude'] != null ? (data['longitude'] as num).toDouble() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'email': email,
      'role': role,
      'deviceId': deviceId,
      'assignedLocationId': assignedLocationId,
      'shiftId': shiftId,
      'shiftStart': shiftStart,
      'shiftEnd': shiftEnd,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'imageUrl': imageUrl,
      'imagePath': imagePath,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}
