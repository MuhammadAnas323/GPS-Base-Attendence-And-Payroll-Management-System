import 'package:cloud_firestore/cloud_firestore.dart';

class PayrollModel {
  final String? id;
  final String userId;
  final String month; // e.g., "January 2026"
  final double basicSalary;
  final double allowances;
  final double deductions;
  final double netSalary;
  final DateTime paidAt;
  final String status;

  PayrollModel({
    this.id,
    required this.userId,
    required this.month,
    required this.basicSalary,
    required this.allowances,
    required this.deductions,
    required this.netSalary,
    required this.paidAt,
    required this.status,
  });

  factory PayrollModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return PayrollModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      month: data['month'] ?? '',
      basicSalary: (data['basicSalary'] ?? 0).toDouble(),
      allowances: (data['allowances'] ?? 0).toDouble(),
      deductions: (data['deductions'] ?? 0).toDouble(),
      netSalary: (data['netSalary'] ?? 0).toDouble(),
      paidAt: (data['paidAt'] as Timestamp).toDate(),
      status: data['status'] ?? 'Unpaid',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'month': month,
      'basicSalary': basicSalary,
      'allowances': allowances,
      'deductions': deductions,
      'netSalary': netSalary,
      'paidAt': Timestamp.fromDate(paidAt),
      'status': status,
    };
  }
}
