import 'package:cloud_firestore/cloud_firestore.dart';

class LeaveRequestModel {
  final String id;
  final String employeeId;
  final String employeeName;
  final DateTime startDate;
  final DateTime endDate;
  final String reason;
  final String leaveType; // sick, annual, casual, etc.
  final String status; // pending, approved, rejected
  final DateTime requestedAt;

  LeaveRequestModel({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.startDate,
    required this.endDate,
    required this.reason,
    this.leaveType = '',
    required this.status,
    required this.requestedAt,
  });

  factory LeaveRequestModel.fromFirestore(DocumentSnapshot doc, String empId, String empName) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return LeaveRequestModel(
      id: doc.id,
      employeeId: empId,
      employeeName: empName,
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      reason: data['reason'] ?? '',
      leaveType: data['leaveType'] ?? data['leave_type'] ?? '',
      status: data['status'] ?? 'pending',
      requestedAt: (data['requestedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'reason': reason,
      'leaveType': leaveType,
      'status': status,
      'requestedAt': Timestamp.fromDate(requestedAt),
    };
  }
}
