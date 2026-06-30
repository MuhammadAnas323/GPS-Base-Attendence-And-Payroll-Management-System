import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/shift_model.dart';
import '../services/shift_service.dart';

class ShiftProvider extends ChangeNotifier {
  final ShiftService _shiftService = ShiftService();
  
  List<ShiftModel> _shifts = [];
  ShiftModel? _currentShift;
  bool _isLoading = false;
  StreamSubscription<List<ShiftModel>>? _shiftsSub;
  StreamSubscription<DocumentSnapshot>? _currentShiftSub;

  List<ShiftModel> get shifts => _shifts;
  ShiftModel? get currentShift => _currentShift;
  bool get isLoading => _isLoading;

  void listenToShifts() {
    _isLoading = true;
    notifyListeners();

    _shiftsSub?.cancel();
    _shiftsSub = _shiftService.getShiftsStream().listen((data) {
      _shifts = data;
      _isLoading = false;
      notifyListeners();
    }, onError: (e) {
      debugPrint('Error listening to shifts: $e');
      _isLoading = false;
      notifyListeners();
    });
  }

  String? _lastShiftId;

  void listenToCurrentShift(String shiftId) {
    if (_lastShiftId == shiftId && _currentShiftSub != null) return;
    _lastShiftId = shiftId;
    
    _currentShiftSub?.cancel();
    _currentShiftSub = FirebaseFirestore.instance
        .collection('shifts')
        .doc(shiftId)
        .snapshots()
        .listen((doc) {
      debugPrint('SHIFT_DEBUG: Received snapshot for $shiftId. Exists: ${doc.exists}');
      if (doc.exists) {
        _currentShift = ShiftModel.fromFirestore(doc);
        debugPrint('SHIFT_DEBUG: Loaded ${_currentShift?.name}: ${_currentShift?.startTime} - ${_currentShift?.endTime}');
      } else {
        _currentShift = null;
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _shiftsSub?.cancel();
    _currentShiftSub?.cancel();
    super.dispose();
  }
}
