import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/employee_provider.dart';
import '../../providers/attendance_provider.dart';
import '../../models/attendance_model.dart';
import '../../models/employee_model.dart';
import '../widgets/custom_avatar.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/shift_provider.dart';
import '../../models/shift_model.dart';
import '../../services/firestore_service.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  @override
  Widget build(BuildContext context) {
    return Consumer3<EmployeeProvider, AttendanceProvider, NavigationProvider>(
      builder: (context, empProvider, attProvider, navProvider, _) {
        final totalEmployees = empProvider.totalCount;
        final presentCount = attProvider.presentCount;
        final lateCount = attProvider.lateCount;
        final onLeaveCount = attProvider.todayOnLeaveCount;
        final absenteesCount = (totalEmployees - presentCount - onLeaveCount).clamp(0, totalEmployees);

        final currentFilter = navProvider.attendanceFilter;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isSmallScreen = constraints.maxWidth < 600;
            return Padding(
              padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (attProvider.error != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: AppColors.error),
                          const SizedBox(width: 12),
                          Expanded(child: Text(attProvider.error!, style: const TextStyle(color: AppColors.error, fontSize: 13))),
                        ],
                      ),
                    ),
                  _buildHeader(isSmallScreen),
                  const SizedBox(height: 24),
                  _buildSummaryCards(presentCount, lateCount, onLeaveCount, absenteesCount, isSmallScreen, navProvider),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _buildEmployeeList(context, empProvider, attProvider, currentFilter),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Groups all attendance by employeeId → shows ONE row per employee.
  Widget _buildEmployeeList(BuildContext context, EmployeeProvider empProvider, AttendanceProvider attProvider, String filter) {
    if (attProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final allAtt = attProvider.allAttendance;

    if (allAtt.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_note, size: 64, color: AppColors.textSecondary),
            SizedBox(height: 12),
            Text('No attendance records found', style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
          ],
        ),
      );
    }

    // Group by employeeId (one row per employee)
    final Map<String, List<AttendanceModel>> byEmployee = {};
    for (final att in allAtt) {
      byEmployee.putIfAbsent(att.employeeId, () => []).add(att);
    }

    // Sort by employee name
    final employeeIds = byEmployee.keys.toList()
      ..sort((a, b) {
        final aName = empProvider.employees.firstWhere((e) => e.id == a, orElse: () => EmployeeModel(id: a, name: a, email: '', role: '', joinedAt: DateTime.now(), department: '', designation: '', isActive: true, assignedShiftIds: [], assignedLocationIds: [])).name;
        final bName = empProvider.employees.firstWhere((e) => e.id == b, orElse: () => EmployeeModel(id: b, name: b, email: '', role: '', joinedAt: DateTime.now(), department: '', designation: '', isActive: true, assignedShiftIds: [], assignedLocationIds: [])).name;
        return aName.compareTo(bName);
      });

    // Apply Filter logic
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final filteredIds = employeeIds.where((empId) {
      if (filter == 'All') return true;
      final todayRecs = byEmployee[empId]!.where((r) => DateFormat('yyyy-MM-dd').format(r.date) == todayStr).toList();
      final status = todayRecs.isEmpty ? 'Absent' : (todayRecs.any((a) => a.status.toLowerCase() == 'late') ? 'Late' : 'Present');
      return status == filter;
    }).toList();

    return Card(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(AppColors.background),
            columnSpacing: 24,
            showCheckboxColumn: false,
            columns: const [
              DataColumn(label: Text('Employee', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Shift', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Clock-In', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Clock-Out', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Working Hrs', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold))),
            ],
            rows: filteredIds.map((empId) {
              final records = byEmployee[empId]!;
              return _buildEmployeeRow(context, empId, records, empProvider);
            }).toList(),
          ),
        ),
      ),
    );
  }

  DataRow _buildEmployeeRow(BuildContext context, String empId, List<AttendanceModel> records, EmployeeProvider empProvider) {
    final emp = empProvider.employees.firstWhere(
      (e) => e.id == empId,
      orElse: () => EmployeeModel(id: empId, name: 'Unknown', email: '', role: '', joinedAt: DateTime.now(), department: '', designation: '', isActive: true, assignedShiftIds: [], assignedLocationIds: []),
    );

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final todayRecords = records.where((r) => DateFormat('yyyy-MM-dd').format(r.date) == todayStr).toList();
    
    String combinedStatus = 'Absent';
    String clockIn = '--:--';
    String clockOut = '--:--';
    String workingHrs = '0.0h';

    if (todayRecords.isNotEmpty) {
      // Find the earliest clock-in and latest clock-out for today
      final firstInToday = todayRecords.where((a) => a.clockIn != null).isNotEmpty
          ? todayRecords.where((a) => a.clockIn != null).map((a) => a.clockIn!).reduce((a, b) => a.isBefore(b) ? a : b)
          : null;
      final lastOutToday = todayRecords.where((a) => a.clockOut != null).isNotEmpty
          ? todayRecords.where((a) => a.clockOut != null).map((a) => a.clockOut!).reduce((a, b) => a.isAfter(b) ? a : b)
          : null;

      combinedStatus = todayRecords.any((r) => r.status.toLowerCase() == 'late') ? 'Late' : 'Present';
      clockIn = firstInToday != null ? DateFormat('hh:mm a').format(firstInToday) : '--:--';
      clockOut = lastOutToday != null ? DateFormat('hh:mm a').format(lastOutToday) : '--:--';
      
      double totalHrsToday = 0;
      if (firstInToday != null && lastOutToday != null) {
        totalHrsToday = lastOutToday.difference(firstInToday).inMinutes / 60.0;
      }
      workingHrs = '${totalHrsToday.toStringAsFixed(1)}h';
    }

    final statusColor = combinedStatus == 'Present' ? AppColors.success : combinedStatus == 'Late' ? AppColors.warning : AppColors.error;

    // Grouping records by date for history
    final Map<String, List<AttendanceModel>> byDate = {};
    for (var r in records) {
      final d = DateFormat('yyyy-MM-dd').format(r.date);
      byDate.putIfAbsent(d, () => []).add(r);
    }

    // Shift Info
    final shiftProvider = context.read<ShiftProvider>();
    final shift = shiftProvider.shifts.firstWhere((s) => emp.assignedShiftIds.contains(s.id), orElse: () => ShiftModel(id: '', name: 'No Shift', startTime: '', endTime: '', graceMinutes: 0, assignedUserIds: []));

    return DataRow(
      onSelectChanged: (_) => _showAttendanceHistory(context, emp, byDate),
      cells: [
        DataCell(Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomAvatar(imageUrl: emp.photoUrl, name: emp.name, radius: 16),
            const SizedBox(width: 8),
            Text(emp.name, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        )),
        DataCell(Text(shift.name)),
        DataCell(Text(clockIn)),
        DataCell(Text(clockOut)),
        DataCell(Text(workingHrs)),
        DataCell(Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            combinedStatus.toUpperCase(),
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor),
          ),
        )),
      ],
    );
  }

  void _showAttendanceHistory(BuildContext context, EmployeeModel employee, Map<String, List<AttendanceModel>> byDate) {
    final sortedDates = byDate.keys.toList()..sort((a, b) => b.compareTo(a));
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            CustomAvatar(imageUrl: employee.photoUrl, name: employee.name, radius: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(employee.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('Full Attendance History', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 560,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.65),
            child: ListView.separated(
              shrinkWrap: true,
              separatorBuilder: (_, __) => const Divider(),
              itemCount: sortedDates.length,
              itemBuilder: (context, index) {
                final dateStr = sortedDates[index];
                final dayRecs = byDate[dateStr]!..sort((a, b) => (a.clockIn ?? DateTime(2099)).compareTo(b.clockIn ?? DateTime(2099)));

                final firstIn = dayRecs.where((a) => a.clockIn != null).isNotEmpty
                    ? dayRecs.where((a) => a.clockIn != null).map((a) => a.clockIn!).reduce((a, b) => a.isBefore(b) ? a : b)
                    : null;
                final lastOut = dayRecs.where((a) => a.clockOut != null).isNotEmpty
                    ? dayRecs.where((a) => a.clockOut != null).map((a) => a.clockOut!).reduce((a, b) => a.isAfter(b) ? a : b)
                    : null;

                String workingHours = '–';
                if (firstIn != null && lastOut != null) {
                  final diff = lastOut.difference(firstIn);
                  workingHours = '${diff.inHours}h ${diff.inMinutes.remainder(60)}m';
                }

                final isLate = dayRecs.any((a) => a.status.toLowerCase() == 'late');
                final statusLabel = isLate ? 'LATE' : 'PRESENT';
                final statusColor = isLate ? AppColors.warning : AppColors.success;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(DateFormat('EEE, MMM dd yyyy').format(DateTime.parse(dateStr)),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            const SizedBox(height: 4),
                            Text(
                              'In: ${firstIn != null ? DateFormat('hh:mm a').format(firstIn) : '–'}   Out: ${lastOut != null ? DateFormat('hh:mm a').format(lastOut) : '–'}   ⏱ $workingHours',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                            if (dayRecs.length > 1)
                              Text('${dayRecs.length} sessions', style: const TextStyle(fontSize: 11, color: AppColors.primary)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(statusLabel, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isSmallScreen) {
    if (isSmallScreen) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Attendance Monitoring', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text('One combined status per employee', style: TextStyle(color: AppColors.textSecondary)),
        ],
      );
    }
    return const Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Attendance Monitoring', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text('Tap any row to view full date-wise history with working hours', style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCards(int present, int late, int onLeave, int absentees, bool isSmallScreen, NavigationProvider navProvider) {
    final currentFilter = navProvider.attendanceFilter;
    final cards = [
      _SummaryData('All', '', currentFilter == 'All' ? AppColors.primary : AppColors.textSecondary),
      _SummaryData('Present', '$present', currentFilter == 'Present' ? AppColors.success : AppColors.textSecondary),
      _SummaryData('Late', '$late', currentFilter == 'Late' ? AppColors.warning : AppColors.textSecondary),
      _SummaryData('Absent', '$absentees', currentFilter == 'Absent' ? AppColors.error : AppColors.textSecondary),
    ];

    if (isSmallScreen) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: cards.map((c) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _buildSummaryItem(c.label, c.value, c.color, 120, () => navProvider.setAttendanceFilter(c.label)),
          )).toList(),
        ),
      );
    }
    return Row(
      children: cards.expand((c) => [
        Expanded(child: _buildSummaryItem(c.label, c.value, c.color, null, () => navProvider.setAttendanceFilter(c.label))),
        const SizedBox(width: 16),
      ]).take(cards.length * 2 - 1).toList(),
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color, double? width, VoidCallback onTap) {
    final isSelected = color != AppColors.textSecondary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.05) : Colors.transparent,
          border: Border.all(color: isSelected ? color.withOpacity(0.2) : AppColors.border.withOpacity(0.5)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            if (value.isNotEmpty)
              Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isSelected ? color : AppColors.textPrimary)),
            Text(label, style: TextStyle(fontSize: 12, color: isSelected ? color : AppColors.textSecondary, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _SummaryData {
  final String label, value;
  final Color color;
  const _SummaryData(this.label, this.value, this.color);
}
