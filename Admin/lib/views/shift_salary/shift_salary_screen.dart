import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/employee_provider.dart';
import '../../providers/shift_provider.dart';
import '../../models/employee_model.dart';
import '../../models/shift_model.dart';
import '../../models/salary_config_model.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../widgets/custom_avatar.dart';

class ShiftSalaryScreen extends StatefulWidget {
  const ShiftSalaryScreen({super.key});

  @override
  State<ShiftSalaryScreen> createState() => _ShiftSalaryScreenState();
}

class _ShiftSalaryScreenState extends State<ShiftSalaryScreen> {
  final FirestoreService _service = FirestoreService();

  // Shift Controllers
  final _shiftNameCtrl = TextEditingController();
  final _startTimeCtrl = TextEditingController();
  final _endTimeCtrl = TextEditingController();
  final _graceMinutesCtrl = TextEditingController(); // Removed default '15'
  String? _editingShiftId;
  List<String> _shiftSelectedUserIds = [];
  bool _isSavingShift = false;
  String _graceUnit = 'Minutes'; // NEW: Grace period unit

  // Salary Controllers
  final _basicSalaryCtrl = TextEditingController();
  final _overtimeRateCtrl = TextEditingController();
  final _deductionCtrl = TextEditingController();
  final _bonusCtrl = TextEditingController();
  String? _salarySelectedUserId;
  bool _isSavingSalary = false;

  final _formKeyShift = GlobalKey<FormState>();
  final _formKeySalary = GlobalKey<FormState>();

  bool _showShiftForm = false;
  bool _showSalaryForm = false;

  @override
  void dispose() {
    _shiftNameCtrl.dispose();
    _startTimeCtrl.dispose();
    _endTimeCtrl.dispose();
    _graceMinutesCtrl.dispose();
    _basicSalaryCtrl.dispose();
    _overtimeRateCtrl.dispose();
    _deductionCtrl.dispose();
    _bonusCtrl.dispose();
    super.dispose();
  }

  Future<void> _selectTime(BuildContext context, TextEditingController ctrl) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null && mounted) {
      setState(() {
        ctrl.text = picked.format(context);
        _autoCalculateGracePeriod();
      });
    }
  }

  void _autoCalculateGracePeriod() {
    if (_startTimeCtrl.text.isEmpty || _endTimeCtrl.text.isEmpty) return;

    try {
      final start = _parseTimeString(_startTimeCtrl.text);
      final end = _parseTimeString(_endTimeCtrl.text);

      if (start == null || end == null) return;

      int durationMinutes = end.difference(start).inMinutes;
      // Handle overnight shifts
      if (durationMinutes < 0) durationMinutes += 24 * 60;

      final durationHours = durationMinutes / 60;

      int grace;
      if (durationHours <= 4) {
        grace = 10;
      } else if (durationHours < 8) {
        grace = 15;
      } else {
        grace = 20;
      }

      _graceMinutesCtrl.text = grace.toString();
      _graceUnit = 'Minutes';
    } catch (e) {
      debugPrint('Error calculating grace period: $e');
    }
  }

  DateTime? _parseTimeString(String timeStr) {
    try {
      // Format is usually "hh:mm AM/PM"
      final format = DateFormat.jm();
      final date = format.parse(timeStr);
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day, date.hour, date.minute);
    } catch (e) {
      return null;
    }
  }

  Future<void> _saveShift(ShiftProvider provider) async {
    if (_shiftNameCtrl.text.isEmpty || _startTimeCtrl.text.isEmpty || _endTimeCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all required fields'), backgroundColor: AppColors.error));
      return;
    }
    if (_shiftSelectedUserIds.isEmpty && _editingShiftId == null) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select at least one user'), backgroundColor: AppColors.error));
       return;
    }
    if (_shiftNameCtrl.text.trim().isEmpty || _startTimeCtrl.text.isEmpty || _endTimeCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all required shift fields'), backgroundColor: AppColors.error));
      return;
    }
    setState(() => _isSavingShift = true);
    try {
      int val = int.tryParse(_graceMinutesCtrl.text.trim()) ?? 0;
      int graceMinutes = val;
      if (_graceUnit == 'Hours') {
        graceMinutes = val * 60;
      } else if (_graceUnit == 'Weekly') {
        graceMinutes = val * 60 * 24 * 7;
      } else if (_graceUnit == 'Monthly') {
        graceMinutes = val * 60 * 24 * 30; // 30 days approximation
      }

      final shift = ShiftModel(
        id: _editingShiftId ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: _shiftNameCtrl.text.trim(),
        startTime: _startTimeCtrl.text.trim(),
        endTime: _endTimeCtrl.text.trim(),
        graceMinutes: graceMinutes,
        assignedUserIds: _shiftSelectedUserIds,
      );

      if (_editingShiftId == null) {
        await provider.addShift(shift);
      } else {
        await provider.updateShift(shift);
      }

      if (mounted) {
        _resetShiftForm();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Shift saved successfully!'), backgroundColor: AppColors.success));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _isSavingShift = false);
    }
  }

  void _resetShiftForm() {
    _editingShiftId = null;
    _shiftNameCtrl.clear();
    _startTimeCtrl.clear();
    _endTimeCtrl.clear();
    _graceMinutesCtrl.clear();
    _graceUnit = 'Minutes';
    _shiftSelectedUserIds = [];
    setState(() {
      _showShiftForm = false;
    });
  }

  void _editShift(ShiftModel shift) {
    setState(() {
      _showShiftForm = true;
      _editingShiftId = shift.id;
      _shiftNameCtrl.text = shift.name;
      _startTimeCtrl.text = shift.startTime;
      _endTimeCtrl.text = shift.endTime;
      
      if (shift.graceMinutes >= 60 * 24 * 30 && shift.graceMinutes % (60 * 24 * 30) == 0) {
        _graceMinutesCtrl.text = (shift.graceMinutes ~/ (60 * 24 * 30)).toString();
        _graceUnit = 'Monthly';
      } else if (shift.graceMinutes >= 60 * 24 * 7 && shift.graceMinutes % (60 * 24 * 7) == 0) {
        _graceMinutesCtrl.text = (shift.graceMinutes ~/ (60 * 24 * 7)).toString();
        _graceUnit = 'Weekly';
      } else if (shift.graceMinutes >= 60 && shift.graceMinutes % 60 == 0) {
        _graceMinutesCtrl.text = (shift.graceMinutes ~/ 60).toString();
        _graceUnit = 'Hours';
      } else {
        _graceMinutesCtrl.text = shift.graceMinutes.toString();
        _graceUnit = 'Minutes';
      }
      
      _shiftSelectedUserIds = List.from(shift.assignedUserIds);
    });
  }

  Future<void> _loadSalaryConfig(String userId) async {
    final config = await _service.getSalaryConfig(userId);
    if (config != null) {
      _basicSalaryCtrl.text = config.basicSalary.toString();
      _overtimeRateCtrl.text = config.overtimeRate.toString();
      _deductionCtrl.text = config.deductionPerAbsent.toString();
      _bonusCtrl.text = config.bonus.toString();
    } else {
      _basicSalaryCtrl.clear();
      _overtimeRateCtrl.clear();
      _deductionCtrl.clear();
      _bonusCtrl.clear();
    }
  }

  Future<void> _saveSalaryConfig(EmployeeProvider empProvider) async {
    if (_salarySelectedUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a user'), backgroundColor: AppColors.error));
      return;
    }
    setState(() => _isSavingSalary = true);
    try {
      final config = SalaryConfigModel(
        userId: _salarySelectedUserId!,
        basicSalary: double.tryParse(_basicSalaryCtrl.text.trim()) ?? 0.0,
        overtimeRate: double.tryParse(_overtimeRateCtrl.text.trim()) ?? 0.0,
        deductionPerAbsent: double.tryParse(_deductionCtrl.text.trim()) ?? 0.0,
        bonus: double.tryParse(_bonusCtrl.text.trim()) ?? 0.0,
      );
      // Still using _service for now as it's simple, but through Provider would be better
      await _service.saveSalaryConfig(config);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Salary configuration saved successfully!'), backgroundColor: AppColors.success));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _isSavingSalary = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Shift & Salary Configuration', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const Text('Manage shifts and salary configurations for employees', style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 24),
            const TabBar(
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              tabs: [
                Tab(text: 'Shift Management'),
                Tab(text: 'Salary Configuration'),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(
              child: TabBarView(
                children: [
                  _buildShiftConfig(),
                  _buildSalaryRules(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShiftConfig() {
    return Consumer2<ShiftProvider, EmployeeProvider>(
      builder: (context, shiftProvider, empProvider, _) {
        if (!_showShiftForm) {
          return SingleChildScrollView(
            child: _buildSavedShifts(shiftProvider),
          );
        }

        return SingleChildScrollView(
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.schedule, color: AppColors.primary),
                              const SizedBox(width: 12),
                              Text(_editingShiftId == null ? 'Create New Shift' : 'Edit Shift', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          TextButton(onPressed: _resetShiftForm, child: const Text('Cancel')),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _buildInputField('Shift Name', 'Please enter shift name', _shiftNameCtrl),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _selectTime(context, _startTimeCtrl),
                              child: AbsorbPointer(child: _buildInputField('Start Time', 'Please enter start time', _startTimeCtrl)),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _selectTime(context, _endTimeCtrl),
                              child: AbsorbPointer(child: _buildInputField('End Time', 'Please enter end time', _endTimeCtrl)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(flex: 2, child: _buildInputField('Grace Period', 'Please enter grace period (minutes)', _graceMinutesCtrl, isNumber: true)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Unit', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textSecondary)),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.02),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppColors.border.withOpacity(0.5)),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _graceUnit,
                                      isExpanded: true,
                                      items: ['Minutes', 'Hours', 'Weekly', 'Monthly'].map((u) => DropdownMenuItem(value: u, child: Text(u, style: const TextStyle(fontSize: 14)))).toList(),
                                      onChanged: (val) => setState(() => _graceUnit = val!),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Text('Assign Shift to Users', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _showUserSelectionDialog(context, empProvider),
                        icon: const Icon(Icons.person_add_outlined, size: 18),
                        label: Text(_shiftSelectedUserIds.isEmpty ? 'Select Users' : '${_shiftSelectedUserIds.length} Users Selected'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          side: const BorderSide(color: AppColors.border),
                        ),
                      ),
                      if (_shiftSelectedUserIds.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _shiftSelectedUserIds.map((uid) {
                            final emp = empProvider.employees.firstWhere((e) => e.id == uid, orElse: () => EmployeeModel(id: uid, name: 'Unknown', email: '', role: '', joinedAt: DateTime.now(), department: '', designation: '', isActive: true, assignedShiftIds: [], assignedLocationIds: []));
                            return Chip(
                              label: Text(emp.name, style: const TextStyle(fontSize: 11)),
                              onDeleted: () => setState(() => _shiftSelectedUserIds.remove(uid)),
                              deleteIconColor: AppColors.error,
                              padding: EdgeInsets.zero,
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _isSavingShift ? null : () => _saveShift(shiftProvider),
                          icon: _isSavingShift
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : Icon(_editingShiftId == null ? Icons.add_task_rounded : Icons.check_circle_outline),
                          label: Text(_isSavingShift ? 'Saving...' : (_editingShiftId == null ? 'Create & Assign Shift' : 'Update Shift')),
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showUserSelectionDialog(BuildContext context, EmployeeProvider empProvider) {
    List<String> tempSelected = List.from(_shiftSelectedUserIds);
    String dialogSearchQuery = '';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final filtered = empProvider.employees.where((e) {
            final q = dialogSearchQuery.toLowerCase();
            return e.name.toLowerCase().contains(q) || e.email.toLowerCase().contains(q);
          }).toList();

          return AlertDialog(
            title: const Text('Select Users for Shift'),
            content: SizedBox(
              width: 400,
              height: 500,
              child: Column(
                children: [
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search employees...',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (val) => setDialogState(() => dialogSearchQuery = val),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(child: Text('No users found'))
                        : ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final emp = filtered[index];
                              final isSelected = tempSelected.contains(emp.id);
                              return CheckboxListTile(
                                value: isSelected,
                                title: Text(emp.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text(emp.email, style: const TextStyle(fontSize: 12)),
                                secondary: CustomAvatar(imageUrl: emp.photoUrl, name: emp.name, radius: 16),
                                onChanged: (val) {
                                  setDialogState(() {
                                    val! ? tempSelected.add(emp.id) : tempSelected.remove(emp.id);
                                  });
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  setState(() => _shiftSelectedUserIds = tempSelected);
                  Navigator.pop(ctx);
                },
                child: const Text('Confirm'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSavedShifts(ShiftProvider provider) {
    final isAdmin = Provider.of<AuthProvider>(context, listen: false).currentAdmin?.isAdmin ?? false;
    final shifts = provider.shifts;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Saved Shifts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                if (isAdmin)
                  ElevatedButton.icon(
                    onPressed: () => setState(() {
                      _resetShiftForm();
                      _showShiftForm = true;
                    }),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Shift'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (provider.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (shifts.isEmpty)
              const Padding(padding: EdgeInsets.all(16), child: Text('No shifts created yet.'))
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: shifts.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, index) {
                  final shift = shifts[index];
                  String graceStr = '';
                  if (shift.graceMinutes >= 60 * 24 * 30 && shift.graceMinutes % (60 * 24 * 30) == 0) {
                    graceStr = '${shift.graceMinutes ~/ (60 * 24 * 30)}mo';
                  } else if (shift.graceMinutes >= 60 * 24 * 7 && shift.graceMinutes % (60 * 24 * 7) == 0) {
                    graceStr = '${shift.graceMinutes ~/ (60 * 24 * 7)}w';
                  } else if (shift.graceMinutes >= 60 && shift.graceMinutes % 60 == 0) {
                    graceStr = '${shift.graceMinutes ~/ 60}h';
                  } else {
                    graceStr = '${shift.graceMinutes}m';
                  }

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(shift.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${shift.startTime} - ${shift.endTime} (Grace: $graceStr)'),
                        if (shift.assignedUserIds.isNotEmpty)
                          Text('Assigned to: ${shift.assignedUserIds.length} users', style: const TextStyle(color: AppColors.primary, fontSize: 12)),
                      ],
                    ),
                    trailing: isAdmin ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _editShift(shift),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppColors.error),
                          onPressed: () => _deleteShift(shift.id, provider),
                        ),
                      ],
                    ) : null,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteShift(String id, ShiftProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Shift'),
        content: const Text('Are you sure you want to delete this shift? This will affect attendance records for assigned users.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await provider.deleteShift(id);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Shift deleted'), backgroundColor: AppColors.success));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error));
      }
    }
  }

  Widget _buildSalaryRules() {
    return Consumer2<ShiftProvider, EmployeeProvider>(
      builder: (context, shiftProvider, empProvider, _) {
        if (!_showSalaryForm) {
          return SingleChildScrollView(
            child: _buildSavedSalaryConfigs(shiftProvider, empProvider),
          );
        }

        return SingleChildScrollView(
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.payments_outlined, color: AppColors.success),
                              SizedBox(width: 12),
                              Text('Salary Configuration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          TextButton(onPressed: _resetSalaryForm, child: const Text('Cancel')),
                        ],
                      ),
                      const SizedBox(height: 24),
                      DropdownButtonFormField<String?>(
                        decoration: const InputDecoration(labelText: 'Select User to Configure'),
                        value: _salarySelectedUserId,
                        items: [
                          const DropdownMenuItem(value: null, child: Text('Select a user')),
                          ...empProvider.employees.map((e) => DropdownMenuItem(value: e.id, child: Text(e.name))),
                        ],
                        onChanged: (val) {
                          setState(() => _salarySelectedUserId = val);
                          if (val != null) _loadSalaryConfig(val);
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildInputField('Basic Salary', 'Please enter salary amount', _basicSalaryCtrl, isNumber: true),
                      const SizedBox(height: 16),
                      _buildInputField('Overtime Rate (per hour)', 'Please enter overtime rate', _overtimeRateCtrl, isNumber: true),
                      const SizedBox(height: 16),
                      _buildInputField('Deduction per Absent', 'Please enter deduction amount', _deductionCtrl, isNumber: true),
                      const SizedBox(height: 16),
                      _buildInputField('Bonus', 'Please enter bonus amount', _bonusCtrl, isNumber: true),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _isSavingSalary ? null : () {
                            if (_basicSalaryCtrl.text.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter salary amount'), backgroundColor: AppColors.error));
                              return;
                            }
                            _saveSalaryConfigByProvider(shiftProvider);
                          },
                          icon: _isSavingSalary
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.check_circle_outline),
                          label: Text(_isSavingSalary ? 'Saving...' : 'Save Configuration'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveSalaryConfigByProvider(ShiftProvider provider) async {
    if (_salarySelectedUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a user'), backgroundColor: AppColors.error));
      return;
    }
    setState(() => _isSavingSalary = true);
    try {
      final config = SalaryConfigModel(
        userId: _salarySelectedUserId!,
        basicSalary: double.tryParse(_basicSalaryCtrl.text.trim()) ?? 0.0,
        overtimeRate: double.tryParse(_overtimeRateCtrl.text.trim()) ?? 0.0,
        deductionPerAbsent: double.tryParse(_deductionCtrl.text.trim()) ?? 0.0,
        bonus: double.tryParse(_bonusCtrl.text.trim()) ?? 0.0,
      );
      await provider.saveSalaryConfig(config);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Salary configuration saved successfully!'), backgroundColor: AppColors.success));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error));
    } finally {
      if (mounted) {
        setState(() {
          _isSavingSalary = false;
          _showSalaryForm = false;
        });
        _resetSalaryForm();
      }
    }
  }

  void _resetSalaryForm() {
    setState(() {
      _salarySelectedUserId = null;
      _basicSalaryCtrl.clear();
      _overtimeRateCtrl.clear();
      _deductionCtrl.clear();
      _bonusCtrl.clear();
      _showSalaryForm = false;
    });
  }

  Widget _buildSavedSalaryConfigs(ShiftProvider shiftProvider, EmployeeProvider empProvider) {
    final isAdmin = Provider.of<AuthProvider>(context, listen: false).currentAdmin?.isAdmin ?? false;
    final configs = shiftProvider.salaryConfigs;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Configured Salaries', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                if (isAdmin)
                  ElevatedButton.icon(
                    onPressed: () => setState(() {
                      _resetSalaryForm();
                      _showSalaryForm = true;
                    }),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Salary'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (configs.isEmpty)
              const Padding(padding: EdgeInsets.all(16), child: Text('No salary configurations found.'))
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: configs.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, index) {
                  final config = configs[index];
                  final emp = empProvider.employees.firstWhere((e) => e.id == config.userId, orElse: () => EmployeeModel(id: config.userId, name: 'Unknown', email: '', role: '', joinedAt: DateTime.now(), department: '', designation: '', isActive: true, assignedShiftIds: [], assignedLocationIds: []));
                  
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CustomAvatar(imageUrl: emp.photoUrl, name: emp.name, radius: 20),
                    title: Text(emp.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Base: ${config.basicSalary} | Bonus: ${config.bonus}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(icon: const Icon(Icons.analytics_outlined, color: AppColors.primary), onPressed: () => _showSalaryBreakdown(context, emp, config)),
                        if (isAdmin) ...[
                          IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () {
                            setState(() {
                              _salarySelectedUserId = config.userId;
                              _showSalaryForm = true;
                            });
                            _loadSalaryConfig(config.userId);
                          }),
                          IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.error), onPressed: () => _deleteSalaryConfig(context, config.userId, shiftProvider)),
                        ],
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showSalaryBreakdown(BuildContext context, EmployeeModel emp, SalaryConfigModel config) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${emp.name}\'s Salary Breakdown'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow('Basic Salary', '${config.basicSalary}'),
            _detailRow('Overtime Rate', '${config.overtimeRate}/hr'),
            _detailRow('Absent Deduction', '${config.deductionPerAbsent}/day'),
            _detailRow('Bonus', '${config.bonus}'),
            const Divider(),
            _detailRow('Total Base', '${config.basicSalary + config.bonus}'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _deleteSalaryConfig(BuildContext context, String userId, ShiftProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Salary Config'),
        content: const Text('Are you sure you want to delete this salary configuration?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await provider.deleteSalaryConfig(userId);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Salary config deleted'), backgroundColor: AppColors.success));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error));
      }
    }
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('$label:', style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(value),
        ],
      ),
    );
  }

  Widget _buildInputField(String label, String placeholder, TextEditingController ctrl, {bool isNumber = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textSecondary)),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: placeholder,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            isDense: true,
            filled: true,
            fillColor: AppColors.primary.withOpacity(0.02),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColors.border.withOpacity(0.5)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColors.border.withOpacity(0.5)),
            ),
          ),
        ),
      ],
    );
  }
}
