import 'package:cloud_firestore/cloud_firestore.dart';

class SalaryConfigModel {
  final String userId;
  final double basicSalary;
  final double overtimeRate;
  final double deductionPerAbsent;
  final double bonus;

  SalaryConfigModel({
    required this.userId,
    required this.basicSalary,
    required this.overtimeRate,
    required this.deductionPerAbsent,
    required this.bonus,
  });

  factory SalaryConfigModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return SalaryConfigModel(
      userId: doc.id,
      basicSalary: (data['basicSalary'] as num?)?.toDouble() ?? 0.0,
      overtimeRate: (data['overtimeRate'] as num?)?.toDouble() ?? 0.0,
      deductionPerAbsent: (data['deductionPerAbsent'] as num?)?.toDouble() ?? 0.0,
      bonus: (data['bonus'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'basicSalary': basicSalary,
      'overtimeRate': overtimeRate,
      'deductionPerAbsent': deductionPerAbsent,
      'bonus': bonus,
    };
  }

  SalaryConfigModel copyWith({
    String? userId,
    double? basicSalary,
    double? overtimeRate,
    double? deductionPerAbsent,
    double? bonus,
  }) {
    return SalaryConfigModel(
      userId: userId ?? this.userId,
      basicSalary: basicSalary ?? this.basicSalary,
      overtimeRate: overtimeRate ?? this.overtimeRate,
      deductionPerAbsent: deductionPerAbsent ?? this.deductionPerAbsent,
      bonus: bonus ?? this.bonus,
    );
  }
}
