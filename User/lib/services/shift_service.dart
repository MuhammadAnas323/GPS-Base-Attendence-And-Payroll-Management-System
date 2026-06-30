import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/shift_model.dart';

class ShiftService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<ShiftModel>> getShiftsStream() {
    return _firestore.collection('shifts').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => ShiftModel.fromFirestore(doc)).toList();
    });
  }

  Future<void> updateShift(ShiftModel shift) async {
    await _firestore.collection('shifts').doc(shift.id).update(shift.toMap());
  }
}
