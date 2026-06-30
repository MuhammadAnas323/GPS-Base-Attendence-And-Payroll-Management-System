import 'package:cloud_firestore/cloud_firestore.dart';

class EmployeeModel {
  final String id;
  final String name;      // maps to 'fullName' in Firestore
  final String email;
  final String role;
  final String department;
  final String designation;
  final bool isActive;
  final String? deviceId;
  final List<String> assignedShiftIds;
  final String? photoUrl;
  final String? photoPath;
  final DateTime joinedAt;
  final List<String> assignedLocationIds;

  bool get isAdmin => role.toLowerCase() == 'admin' || role.toLowerCase() == 'superadmin';
  bool get isManager => role.toLowerCase() == 'manager' || isAdmin;
  bool get isEmployee => !isAdmin && !isManager;

  EmployeeModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.department,
    required this.designation,
    required this.isActive,
    this.deviceId,
    required this.assignedShiftIds,
    this.photoUrl,
    this.photoPath,
    required this.joinedAt,
    required this.assignedLocationIds,
  });

  factory EmployeeModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    // Handle migration from shiftId to assignedShiftIds
    List<String> shifts = [];
    if (data['assignedShiftIds'] != null) {
      shifts = List<String>.from(data['assignedShiftIds']);
    } else if (data['shiftId'] != null && data['shiftId'].toString().isNotEmpty) {
      shifts = [data['shiftId'].toString()];
    }

    return EmployeeModel(
      id: doc.id,
      // Support both 'fullName' (mobile app) and 'name' (admin panel)
      name: data['fullName'] ?? data['name'] ?? '',
      email: data['email'] ?? '',
      role: data['role'] ?? 'Employee',
      department: data['department'] ?? '',
      designation: data['designation'] ?? '',
      isActive: data['isActive'] ?? true,
      deviceId: data['deviceId'],
      assignedShiftIds: shifts,
      photoUrl: data['photoUrl'] ?? data['profileImageUrl'] ?? data['imageUrl'],
      photoPath: data['photoPath'],
      joinedAt: (data['createdAt'] as Timestamp?)?.toDate() ??
                (data['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      assignedLocationIds: List<String>.from(data['assignedLocationIds'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'fullName': name,
      'email': email,
      'role': role,
      'department': department,
      'designation': designation,
      'isActive': isActive,
      'deviceId': deviceId,
      'assignedShiftIds': assignedShiftIds,
      'photoUrl': photoUrl,
      'photoPath': photoPath,
      'joinedAt': Timestamp.fromDate(joinedAt),
      'assignedLocationIds': assignedLocationIds,
    };
  }

  EmployeeModel copyWith({
    String? id,
    String? name,
    String? email,
    String? role,
    String? department,
    String? designation,
    bool? isActive,
    String? deviceId,
    List<String>? assignedShiftIds,
    String? photoUrl,
    String? photoPath,
    DateTime? joinedAt,
    List<String>? assignedLocationIds,
  }) {
    return EmployeeModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      department: department ?? this.department,
      designation: designation ?? this.designation,
      isActive: isActive ?? this.isActive,
      deviceId: deviceId ?? this.deviceId,
      assignedShiftIds: assignedShiftIds ?? this.assignedShiftIds,
      photoUrl: photoUrl ?? this.photoUrl,
      photoPath: photoPath ?? this.photoPath,
      joinedAt: joinedAt ?? this.joinedAt,
      assignedLocationIds: assignedLocationIds ?? this.assignedLocationIds,
    );
  }
}
