import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/employee_model.dart';
import '../../models/location_model.dart';
import '../../models/shift_model.dart';
import '../../providers/employee_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/shift_provider.dart';
import '../../providers/attendance_provider.dart';
import '../../services/firestore_service.dart';
import '../../models/salary_config_model.dart';
import '../widgets/custom_avatar.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedRole = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Consumer2<EmployeeProvider, AttendanceProvider>(
        builder: (context, vm, attProvider, _) {
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                const SizedBox(height: 20),
                _buildStats(vm),
                const SizedBox(height: 20),
                _buildSearchBar(vm),
                const SizedBox(height: 16),
                Expanded(
                  child: _buildTable(context, vm, attProvider),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Employees', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text('Manage employee details and assignments', style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.location_on_outlined, size: 24),
              tooltip: 'Manage Global Locations',
              onPressed: () => _showGlobalLocationsDialog(context),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: () => _showAddDialog(context, context.read<EmployeeProvider>()),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Employee'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStats(EmployeeProvider vm) {
    final total = vm.employees.length;
    final active = vm.employees.where((e) => e.isActive).length;
    return Row(
      children: [
        _statCard('Total Employees', total.toString(), Icons.people, AppColors.primary),
        const SizedBox(width: 16),
        _statCard('Active', active.toString(), Icons.check_circle, AppColors.success),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(EmployeeProvider vm) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by name or email...',
              prefixIcon: const Icon(Icons.search, size: 20),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (val) => setState(() => _searchQuery = val),
          ),
        ),
        const SizedBox(width: 12),
        DropdownButton<String>(
          value: _selectedRole,
          items: ['All', 'Admin', 'Employee', 'Manager'].map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
          onChanged: (val) => setState(() => _selectedRole = val!),
        ),
      ],
    );
  }

  Widget _buildTable(BuildContext context, EmployeeProvider vm, AttendanceProvider attProvider) {
    final filtered = vm.employees.where((e) {
      final matchesSearch = e.name.toLowerCase().contains(_searchQuery.toLowerCase()) || 
                           e.email.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesRole = _selectedRole == 'All' || e.role == _selectedRole;
      return matchesSearch && matchesRole;
    }).toList();

    if (vm.isLoading) return const Center(child: CircularProgressIndicator());

    return Card(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('EMPLOYEE')),
            DataColumn(label: Text('ROLE')),
            DataColumn(label: Text('DEPARTMENT')),
            DataColumn(label: Text('STATUS')),
            DataColumn(label: Text('ACTIONS')),
          ],
          rows: filtered.map((emp) => DataRow(cells: [
            DataCell(Row(
              children: [
                CustomAvatar(imageUrl: emp.photoUrl, name: emp.name, radius: 16),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(emp.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(emp.email, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ],
            )),
            DataCell(Text(emp.role)),
            DataCell(Text(emp.department)),
            DataCell(Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: emp.isActive ? AppColors.success.withOpacity(0.1) : AppColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(emp.isActive ? 'Active' : 'Inactive', 
                style: TextStyle(color: emp.isActive ? AppColors.success : AppColors.error, fontSize: 12)),
            )),
            DataCell(Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  onPressed: () => _showEditDialog(context, emp, vm),
                ),
                IconButton(
                  icon: Icon(emp.isActive ? Icons.block : Icons.check_circle_outline, size: 18),
                  onPressed: () => vm.toggleEmployeeStatus(emp.id, emp.isActive),
                ),
              ],
            )),
          ])).toList(),
        ),
      ),
    );
  }

  void _showAddDialog(BuildContext context, EmployeeProvider vm) {
    // Implementation for Add Dialog (Simple placeholder or actual if needed)
    // For now focus on the Edit Dialog as requested
  }

  void _showEditDialog(BuildContext context, EmployeeModel emp, EmployeeProvider vm) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _EmployeeEditDialog(emp: emp, vm: vm),
    );
  }

  void _showGlobalLocationsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => const _GlobalLocationsDialog(),
    );
  }
}

class _EmployeeEditDialog extends StatefulWidget {
  final EmployeeModel emp;
  final EmployeeProvider vm;

  const _EmployeeEditDialog({required this.emp, required this.vm});

  @override
  State<_EmployeeEditDialog> createState() => _EmployeeEditDialogState();
}

class _EmployeeEditDialogState extends State<_EmployeeEditDialog> {
  late TextEditingController nameCtrl;
  late TextEditingController emailCtrl;
  late TextEditingController deptCtrl;
  late TextEditingController desigCtrl;
  late TextEditingController roleCtrl;
  late TextEditingController salaryCtrl;
  
  late TextEditingController addressCtrl;
  late TextEditingController latCtrl;
  late TextEditingController lngCtrl;
  
  late TextEditingController shiftNameCtrl;
  late TextEditingController startTimeCtrl;
  late TextEditingController endTimeCtrl;

  late List<String> selectedLocationIds;
  late List<String> selectedShiftIds;
  bool _isSaving = false;
  Uint8List? selectedImageBytes;

  @override
  void initState() {
    super.initState();
    nameCtrl = TextEditingController(text: widget.emp.name);
    emailCtrl = TextEditingController(text: widget.emp.email);
    deptCtrl = TextEditingController(text: widget.emp.department);
    desigCtrl = TextEditingController(text: widget.emp.designation);
    roleCtrl = TextEditingController(text: widget.emp.role);
    salaryCtrl = TextEditingController();
    
    selectedLocationIds = List.from(widget.emp.assignedLocationIds);
    selectedShiftIds = List.from(widget.emp.assignedShiftIds);

    addressCtrl = TextEditingController();
    latCtrl = TextEditingController();
    lngCtrl = TextEditingController();
    shiftNameCtrl = TextEditingController();
    startTimeCtrl = TextEditingController();
    endTimeCtrl = TextEditingController();

    FirestoreService().getSalaryConfig(widget.emp.id).then((config) {
      if (config != null && mounted) {
        setState(() => salaryCtrl.text = config.basicSalary.toString());
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSelectionDetails());
  }

  void _loadSelectionDetails() {
    if (selectedLocationIds.isNotEmpty) {
      final loc = context.read<LocationProvider>().locations.firstWhere(
        (l) => l.id == selectedLocationIds.first,
        orElse: () => LocationModel(id: '', name: '', address: '', latitude: 0, longitude: 0, radius: 0, isActive: true),
      );
      if (loc.id.isNotEmpty) {
        addressCtrl.text = loc.address;
        latCtrl.text = loc.latitude.toString();
        lngCtrl.text = loc.longitude.toString();
      }
    }
    if (selectedShiftIds.isNotEmpty) {
      final shift = context.read<ShiftProvider>().shifts.firstWhere(
        (s) => s.id == selectedShiftIds.first,
        orElse: () => ShiftModel(id: '', name: '', startTime: '', endTime: '', graceMinutes: 0),
      );
      if (shift.id.isNotEmpty) {
        shiftNameCtrl.text = shift.name;
        startTimeCtrl.text = shift.startTime;
        endTimeCtrl.text = shift.endTime;
      }
    }
  }

  @override
  void dispose() {
    nameCtrl.dispose(); emailCtrl.dispose(); deptCtrl.dispose();
    desigCtrl.dispose(); roleCtrl.dispose(); salaryCtrl.dispose();
    addressCtrl.dispose(); latCtrl.dispose(); lngCtrl.dispose();
    shiftNameCtrl.dispose(); startTimeCtrl.dispose(); endTimeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.edit, color: AppColors.primary),
          const SizedBox(width: 12),
          const Text('Edit Employee Profile'),
        ],
      ),
      content: SizedBox(
        width: 700,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _section('Personal Details'),
              _field(nameCtrl, 'Full Name', Icons.person),
              _field(emailCtrl, 'Email Address', Icons.email),
              Row(
                children: [
                  Expanded(child: _field(deptCtrl, 'Department', Icons.business)),
                  const SizedBox(width: 12),
                  Expanded(child: _field(desigCtrl, 'Designation', Icons.badge)),
                ],
              ),
              Row(
                children: [
                  Expanded(child: _field(roleCtrl, 'Role', Icons.security)),
                  const SizedBox(width: 12),
                  Expanded(child: _field(salaryCtrl, 'Salary', Icons.payments, isNumeric: true)),
                ],
              ),
              const Divider(height: 32),
              _section('Location Settings (Deep Edit)'),
              DropdownButtonFormField<String>(
                value: selectedLocationIds.isNotEmpty ? selectedLocationIds.first : null,
                items: context.watch<LocationProvider>().locations.map((l) => 
                  DropdownMenuItem(value: l.id, child: Text(l.name))).toList(),
                onChanged: (val) {
                  if (val != null) setState(() {
                    selectedLocationIds = [val];
                    _loadSelectionDetails();
                  });
                },
                decoration: const InputDecoration(labelText: 'Assigned Location', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              _field(addressCtrl, 'Coordinate Address', Icons.map),
              Row(
                children: [
                  Expanded(child: _field(latCtrl, 'Latitude', Icons.location_on, isNumeric: true)),
                  const SizedBox(width: 12),
                  Expanded(child: _field(lngCtrl, 'Longitude', Icons.location_on, isNumeric: true)),
                ],
              ),
              const Divider(height: 32),
              _section('Shift Settings (Deep Edit)'),
              DropdownButtonFormField<String>(
                value: selectedShiftIds.isNotEmpty ? selectedShiftIds.first : null,
                items: context.watch<ShiftProvider>().shifts.map((s) => 
                  DropdownMenuItem(value: s.id, child: Text(s.name))).toList(),
                onChanged: (val) {
                  if (val != null) setState(() {
                    selectedShiftIds = [val];
                    _loadSelectionDetails();
                  });
                },
                decoration: const InputDecoration(labelText: 'Assigned Shift', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              _field(shiftNameCtrl, 'Custom Shift Name', Icons.timer),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: startTimeCtrl,
                      readOnly: true,
                      onTap: () => _pickTime(startTimeCtrl),
                      decoration: const InputDecoration(labelText: 'Start Time', prefixIcon: Icon(Icons.login), border: OutlineInputBorder()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: endTimeCtrl,
                      readOnly: true,
                      onTap: () => _pickTime(endTimeCtrl),
                      decoration: const InputDecoration(labelText: 'End Time', prefixIcon: Icon(Icons.logout), border: OutlineInputBorder()),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
          onPressed: _isSaving ? null : _handleSave,
          child: _isSaving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save Changes'),
        ),
      ],
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary)),
  );

  Widget _field(TextEditingController ctrl, String label, IconData icon, {bool isNumeric = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: ctrl,
      keyboardType: isNumeric ? const TextInputType.numberWithOptions(decimal: true) : null,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 20), border: const OutlineInputBorder(), isDense: true),
    ),
  );

  Future<void> _pickTime(TextEditingController ctrl) async {
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (picked != null) setState(() => ctrl.text = picked.format(context));
  }

  Future<void> _handleSave() async {
    setState(() => _isSaving = true);
    try {
      if (selectedLocationIds.isNotEmpty) {
        final locId = selectedLocationIds.first;
        final base = context.read<LocationProvider>().locations.firstWhere((l) => l.id == locId);
        final loc = LocationModel(
          id: locId, name: base.name, address: addressCtrl.text,
          latitude: double.tryParse(latCtrl.text) ?? 0, longitude: double.tryParse(lngCtrl.text) ?? 0,
          radius: base.radius, isActive: true,
        );
        await context.read<LocationProvider>().updateLocation(loc);
      }
      if (selectedShiftIds.isNotEmpty) {
        final shiftId = selectedShiftIds.first;
        final shift = ShiftModel(
          id: shiftId, name: shiftNameCtrl.text, startTime: startTimeCtrl.text,
          endTime: endTimeCtrl.text, graceMinutes: 15,
        );
        await context.read<ShiftProvider>().updateShift(shift);
      }
      final updated = widget.emp.copyWith(
        name: nameCtrl.text, email: emailCtrl.text, role: roleCtrl.text,
        department: deptCtrl.text, designation: desigCtrl.text,
        assignedLocationIds: selectedLocationIds, assignedShiftIds: selectedShiftIds,
      );
      await widget.vm.updateEmployee(updated);
      final sal = double.tryParse(salaryCtrl.text) ?? 0;
      final currentConfig = await FirestoreService().getSalaryConfig(widget.emp.id);
      final newConfig = (currentConfig ?? SalaryConfigModel(
        userId: widget.emp.id,
        basicSalary: sal,
        overtimeRate: 0,
        deductionPerAbsent: 0,
        bonus: 0,
      )).copyWith(basicSalary: sal);
      await FirestoreService().saveSalaryConfig(newConfig);
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Updated successfully')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

class _GlobalLocationsDialog extends StatefulWidget {
  const _GlobalLocationsDialog();
  @override
  State<_GlobalLocationsDialog> createState() => _GlobalLocationsDialogState();
}

class _GlobalLocationsDialogState extends State<_GlobalLocationsDialog> {
  final nameCtrl = TextEditingController();
  final latCtrl = TextEditingController();
  final lngCtrl = TextEditingController();
  final radiusCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  String? selectedPersonId;
  LocationModel? _editingLoc;
  bool _isSaving = false;

  @override
  void dispose() {
    nameCtrl.dispose(); latCtrl.dispose(); lngCtrl.dispose();
    radiusCtrl.dispose(); addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Manage Global Locations'),
      content: SizedBox(
        width: 500, height: 600,
        child: Column(
          children: [
            _form(),
            const Divider(height: 32),
            const Align(alignment: Alignment.centerLeft, child: Text('Existing Locations', style: TextStyle(fontWeight: FontWeight.bold))),
            Expanded(child: _list()),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    );
  }

  Widget _form() => Column(
    children: [
      TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
      Row(children: [
        Expanded(child: TextField(controller: latCtrl, decoration: const InputDecoration(labelText: 'Lat'))),
        const SizedBox(width: 8),
        Expanded(child: TextField(controller: lngCtrl, decoration: const InputDecoration(labelText: 'Lng'))),
      ]),
      TextField(controller: radiusCtrl, decoration: const InputDecoration(labelText: 'Radius')),
      TextField(controller: addressCtrl, decoration: const InputDecoration(labelText: 'Address')),
      const SizedBox(height: 12),
      ElevatedButton(
        onPressed: _isSaving ? null : _save,
        child: Text(_editingLoc == null ? 'Add' : 'Update'),
      )
    ],
  );

  Widget _list() {
    final locs = context.watch<LocationProvider>().locations;
    return ListView.builder(
      itemCount: locs.length,
      itemBuilder: (context, i) {
        final l = locs[i];
        return ListTile(
          title: Text(l.name),
          subtitle: Text(l.address),
          trailing: IconButton(icon: const Icon(Icons.edit), onPressed: () => setState(() {
            _editingLoc = l;
            nameCtrl.text = l.name; latCtrl.text = l.latitude.toString();
            lngCtrl.text = l.longitude.toString(); radiusCtrl.text = l.radius.toString();
            addressCtrl.text = l.address;
          })),
        );
      },
    );
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final l = LocationModel(
      id: _editingLoc?.id ?? '', name: nameCtrl.text, address: addressCtrl.text,
      latitude: double.tryParse(latCtrl.text) ?? 0, longitude: double.tryParse(lngCtrl.text) ?? 0,
      radius: double.tryParse(radiusCtrl.text) ?? 100, isActive: true,
    );
    if (_editingLoc == null) await context.read<LocationProvider>().addLocation(l);
    else await context.read<LocationProvider>().updateLocation(l);
    nameCtrl.clear(); latCtrl.clear(); lngCtrl.clear(); radiusCtrl.clear(); addressCtrl.clear();
    setState(() { _editingLoc = null; _isSaving = false; });
  }
}
