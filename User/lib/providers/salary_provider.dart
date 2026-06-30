import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/salary_config_model.dart';
import '../services/salary_service.dart';

class SalaryProvider extends ChangeNotifier {
  final SalaryService _salaryService = SalaryService();
  
  SalaryConfigModel? _salaryConfig;
  bool _isLoading = false;
  StreamSubscription<SalaryConfigModel>? _salarySub;

  SalaryConfigModel? get salaryConfig => _salaryConfig;
  bool get isLoading => _isLoading;

  void listenToSalaryConfig(String userId) {
    _isLoading = true;
    _salaryConfig = null;
    notifyListeners();

    _salarySub?.cancel();
    _salarySub = _salaryService.getSalaryConfigStream(userId).listen((data) {
      _salaryConfig = data;
      _isLoading = false;
      notifyListeners();
    }, onError: (e) {
      debugPrint('Error listening to salary config: $e');
      _salaryConfig = SalaryConfigModel.empty(userId);
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> fetchSalaryConfig(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _salaryConfig = await _salaryService.getSalaryConfig(userId);
    } catch (e) {
      debugPrint('Error fetching salary config: $e');
      _salaryConfig = SalaryConfigModel.empty(userId);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _salarySub?.cancel();
    super.dispose();
  }
}
