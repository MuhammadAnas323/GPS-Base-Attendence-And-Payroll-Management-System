import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/payroll_model.dart';

class PayrollService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  Stream<List<PayrollModel>> getPayrollHistory(String userId) {
    return _firestore
        .collection('Payroll')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          List<PayrollModel> list = snapshot.docs
              .map((doc) => PayrollModel.fromFirestore(doc))
              .toList();
          
          // Sort in-memory to avoid index requirement
          list.sort((a, b) => b.paidAt.compareTo(a.paidAt));
          
          return list;
        });
  }

  Future<PayrollModel?> getCurrentMonthPayroll(String userId, String month) async {
    QuerySnapshot query = await _firestore
        .collection('Payroll')
        .where('userId', isEqualTo: userId)
        .where('month', isEqualTo: month)
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      return PayrollModel.fromFirestore(query.docs.first);
    }
    return null;
  }
}
