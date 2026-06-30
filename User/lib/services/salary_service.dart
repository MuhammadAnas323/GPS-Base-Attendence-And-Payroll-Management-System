import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/salary_config_model.dart';

class SalaryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<SalaryConfigModel> getSalaryConfigStream(String userId) {
    return _firestore
        .collection('salary_config')
        .doc(userId)
        .snapshots()
        .map((doc) => SalaryConfigModel.fromFirestore(doc));
  }

  Future<SalaryConfigModel> getSalaryConfig(String userId) async {
    final doc = await _firestore.collection('salary_config').doc(userId).get();
    return SalaryConfigModel.fromFirestore(doc);
  }

  Future<void> updateSalaryConfig(SalaryConfigModel config) async {
    await _firestore
        .collection('salary_config')
        .doc(config.userId)
        .set(config.toMap(), SetOptions(merge: true));
  }
}
