import 'package:cloud_firestore/cloud_firestore.dart';

class SalaryConfigModel {
  final String userId;
  final int basicSalary;
  final int bonus;
  final int deductionPerAbsent;
  final int overtimeRate;
  final int deductionPerHour;
  final int hourlyOvertimeSalary;

  SalaryConfigModel({
    required this.userId,
    this.basicSalary = 0,
    this.bonus = 0,
    this.deductionPerAbsent = 0,
    this.overtimeRate = 0,
    this.deductionPerHour = 0,
    this.hourlyOvertimeSalary = 0,
  });

  factory SalaryConfigModel.fromFirestore(DocumentSnapshot doc) {
    if (!doc.exists) {
      return SalaryConfigModel(userId: doc.id);
    }
    final data = doc.data() as Map<String, dynamic>;
    return SalaryConfigModel(
      userId: doc.id,
      basicSalary: (data['basicSalary'] ?? 0).toInt(),
      bonus: (data['bonus'] ?? 0).toInt(),
      deductionPerAbsent: (data['deductionPerAbsent'] ?? 0).toInt(),
      overtimeRate: (data['overtimeRate'] ?? 0).toInt(),
      deductionPerHour: (data['deductionPerHour'] ?? 0).toInt(),
      hourlyOvertimeSalary: (data['hourlyOvertimeSalary'] ?? 0).toInt(),
    );
  }

  factory SalaryConfigModel.empty(String userId) {
    return SalaryConfigModel(userId: userId);
  }

  Map<String, dynamic> toMap() {
    return {
      'basicSalary': basicSalary,
      'bonus': bonus,
      'deductionPerAbsent': deductionPerAbsent,
      'overtimeRate': overtimeRate,
      'deductionPerHour': deductionPerHour,
      'hourlyOvertimeSalary': hourlyOvertimeSalary,
    };
  }
}
