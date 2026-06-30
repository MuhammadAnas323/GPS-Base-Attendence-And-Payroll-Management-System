import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import 'package:file_saver/file_saver.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'dart:typed_data';
import '../../core/constants/app_colors.dart';
import '../../services/firestore_service.dart';
import '../../models/attendance_model.dart';
import '../../models/employee_model.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final FirestoreService _service = FirestoreService();
  
  DateTime? _startDate;
  DateTime? _endDate;
  String _selectedEmployeeId = 'all';
  String _selectedMonth = DateFormat('MMMM YYYY').format(DateTime.now());

  List<AttendanceModel> _reportData = [];
  bool _isLoading = false;

  DateTime? _tempStartDate;
  DateTime? _tempEndDate;
  String _tempEmployeeId = 'all';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = now;
    _tempStartDate = _startDate;
    _tempEndDate = _endDate;
  }

  void _applyFilters() {
    setState(() {
      _startDate = _tempStartDate;
      _endDate = _tempEndDate;
      _selectedEmployeeId = _tempEmployeeId;
    });
  }

  void _resetFilters() {
    final now = DateTime.now();
    setState(() {
      _tempStartDate = DateTime(now.year, now.month, 1);
      _tempEndDate = now;
      _tempEmployeeId = 'all';
      _applyFilters();
    });
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _tempStartDate!, end: _tempEndDate!),
      firstDate: DateTime(2023),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _tempStartDate = picked.start;
        _tempEndDate = picked.end;
      });
    }
  }

  Widget _buildFilters(bool isSmallScreen) {
    return Container(
      padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.filter_list, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              const Text('Filter Records', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const Spacer(),
              TextButton(onPressed: _resetFilters, child: const Text('Reset All', style: TextStyle(color: AppColors.error))),
            ],
          ),
          const SizedBox(height: 20),
          if (isSmallScreen) ...[
            _filterGroup(
              'Date Range',
              InkWell(
                onTap: _selectDateRange,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border.withOpacity(0.8)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month, size: 18, color: AppColors.textSecondary),
                      const SizedBox(width: 10),
                      Text('${DateFormat('MMM dd').format(_tempStartDate!)} - ${DateFormat('MMM dd').format(_tempEndDate!)}'),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _filterGroup(
              'Employee',
              StreamBuilder<List<EmployeeModel>>(
                stream: _service.getEmployees(),
                builder: (context, snapshot) {
                  final employees = snapshot.data ?? [];
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border.withOpacity(0.8)),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _tempEmployeeId,
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem(value: 'all', child: Text('All Employees')),
                          ...employees.map((e) => DropdownMenuItem(value: e.id, child: Text(e.name))),
                        ],
                        onChanged: (val) => setState(() => _tempEmployeeId = val ?? 'all'),
                        hint: const Text('Select Employee'), // Added hint
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _applyFilters,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Apply Filters'),
              ),
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: _filterGroup(
                    'Date Range',
                    InkWell(
                      onTap: _selectDateRange,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border.withOpacity(0.8)),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_month, size: 18, color: AppColors.textSecondary),
                            const SizedBox(width: 10),
                            Text('${DateFormat('MMM dd').format(_tempStartDate!)} - ${DateFormat('MMM dd').format(_tempEndDate!)}'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _filterGroup(
                    'Employee',
                    StreamBuilder<List<EmployeeModel>>(
                      stream: _service.getEmployees(),
                      builder: (context, snapshot) {
                        final employees = snapshot.data ?? [];
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.border.withOpacity(0.8)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _tempEmployeeId,
                              isExpanded: true,
                              items: [
                                const DropdownMenuItem(value: 'all', child: Text('All Employees')),
                                ...employees.map((e) => DropdownMenuItem(value: e.id, child: Text(e.name))),
                              ],
                              onChanged: (val) => setState(() => _tempEmployeeId = val ?? 'all'),
                              hint: const Text('Select Employee'), // Added hint
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                 const SizedBox(width: 16),
                 Padding(
                   padding: const EdgeInsets.only(top: 20),
                   child: SizedBox(
                     height: 44,
                     width: 120,
                     child: ElevatedButton(
                       onPressed: _applyFilters,
                       style: ElevatedButton.styleFrom(
                         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                         padding: const EdgeInsets.symmetric(horizontal: 20),
                       ),
                       child: const Text('Apply'),
                     ),
                   ),
                 ),
               ],
             ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmallScreen = constraints.maxWidth < 700;
        return SingleChildScrollView(
          padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reports & Payroll Export',
                style: TextStyle(fontSize: isSmallScreen ? 20 : 24, fontWeight: FontWeight.bold),
              ),
              const Text('Generate and download attendance reports for payroll', style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 32),
              _buildFilters(isSmallScreen),
              const SizedBox(height: 24),
              _buildReportActions(isSmallScreen),
              const SizedBox(height: 24),
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.6,
                child: _buildReportPreview(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _filterGroup(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
        const SizedBox(height: 8),
        child,
      ],
    );
  }

  Widget _buildReportActions(bool isSmallScreen) {
    if (isSmallScreen) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Report Preview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _exportToPdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('PDF'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _exportToExcel,
                  icon: const Icon(Icons.table_view_outlined, size: 18),
                  label: const Text('XLSX'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                ),
              ),
            ],
          ),
        ],
      );
    }
    return Row(
      children: [
        const Text('Report Preview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const Spacer(),
        OutlinedButton.icon(
          onPressed: _exportToPdf,
          icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
          label: const Text('Export PDF'),
        ),
        const SizedBox(width: 12),
        ElevatedButton.icon(
          onPressed: _exportToExcel,
          icon: const Icon(Icons.table_view_outlined, size: 18),
          label: const Text('Export XLSX'),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
        ),
      ],
    );
  }

  Future<void> _exportToPdf() async {
    if (_reportData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No data to export')));
      return;
    }

    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Header(level: 0, child: pw.Text('Attendance Report')),
          pw.SizedBox(height: 20),
          pw.TableHelper.fromTextArray(
            headers: ['Employee', 'Date', 'Clock In', 'Clock Out', 'Status', 'Hrs'],
            data: _reportData.map((row) => [
              row.employeeName,
              DateFormat('yyyy-MM-dd').format(row.date),
              row.clockIn != null ? DateFormat('hh:mm a').format(row.clockIn!) : '—',
              row.clockOut != null ? DateFormat('hh:mm a').format(row.clockOut!) : '—',
              row.status.toUpperCase(),
              _calculateTotalHours(row.clockIn, row.clockOut),
            ]).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            cellAlignment: pw.Alignment.centerLeft,
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  Widget _buildReportPreview() {
    return StreamBuilder<List<AttendanceModel>>(
      stream: _service.getAttendanceStream(
        employeeId: _selectedEmployeeId,
        startDate: _startDate,
        endDate: _endDate,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data ?? [];
        _reportData = data; // Cache for export

        if (data.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.search_off_rounded, size: 48, color: AppColors.textSecondary),
                SizedBox(height: 12),
                Text('No records found for this criteria', style: TextStyle(color: AppColors.textSecondary)),
              ],
            ),
          );
        }

        // Group data by employee
        final Map<String, List<AttendanceModel>> byEmployee = {};
        for (final row in data) {
          byEmployee.putIfAbsent(row.employeeId, () => []).add(row);
        }

        final employeeIds = byEmployee.keys.toList();

        return StreamBuilder<List<EmployeeModel>>(
          stream: _service.getEmployees(),
          builder: (context, empSnap) {
            final employees = empSnap.data ?? [];
            final nameMap = {for (var e in employees) e.id: e.name};

            return Card(
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(AppColors.background),
                  showCheckboxColumn: false,
                  columns: const [
                    DataColumn(label: Text('Employee', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Total Records', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Present', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Late', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Avg. Hrs', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold))),
                  ],
                  rows: employeeIds.map((empId) {
                    final records = byEmployee[empId]!;
                    final latest = records.first; // For name and current status
                    final empName = nameMap[empId] ?? latest.employeeName;
                    
                    final presentCount = records.where((r) => r.status.toLowerCase() == 'present').length;
                    final lateCount = records.where((r) => r.status.toLowerCase() == 'late').length;
                    
                    double totalHrs = 0;
                    int count = 0;
                    for (var r in records) {
                      if (r.clockIn != null && r.clockOut != null) {
                        totalHrs += r.clockOut!.difference(r.clockIn!).inMinutes / 60.0;
                        count++;
                      }
                    }
                    final avgHrs = count > 0 ? (totalHrs / count).toStringAsFixed(1) : '—';

                    return DataRow(
                      onSelectChanged: (_) => _showEmployeeHistoryDialog(context, empName, records),
                      cells: [
                        DataCell(Text(empName, style: const TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text('${records.length}')),
                    DataCell(Text('$presentCount')),
                    DataCell(Text('$lateCount')),
                    DataCell(Text(avgHrs)),
                    DataCell(_statusBadge(latest.status)),
                  ],
                );
              }).toList(),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showEmployeeHistoryDialog(BuildContext context, String name, List<AttendanceModel> records) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Attendance History: $name'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: records.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (context, i) {
              final r = records[i];
              final isLeave = r.status.toLowerCase() == 'leave' || r.status.toLowerCase() == 'on_leave';
              return ListTile(
                title: Text(DateFormat('EEEE, MMM dd, yyyy').format(r.date)),
                subtitle: Text(isLeave 
                  ? 'Status: LEAVE' 
                  : 'Time: ${r.clockIn != null ? DateFormat('hh:mm a').format(r.clockIn!) : "—"} to ${r.clockOut != null ? DateFormat('hh:mm a').format(r.clockOut!) : "—"}'),
                trailing: _statusBadge(r.status),
              );
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _statusBadge(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'present': color = AppColors.success; break;
      case 'late': color = AppColors.warning; break;
      case 'on_leave': 
      case 'leave': color = AppColors.info; break;
      case 'absent': color = AppColors.error; break;
      default: color = AppColors.textSecondary;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
      child: Text(status.toUpperCase(), style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  String _calculateTotalHours(DateTime? clockIn, DateTime? clockOut) {
    if (clockIn == null || clockOut == null) return '—';
    final diff = clockOut.difference(clockIn);
    final hrs = diff.inMinutes / 60.0;
    return hrs.toStringAsFixed(1);
  }

  Future<void> _exportToExcel() async {
    if (_reportData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No data to export')));
      return;
    }

    final xlsio.Workbook workbook = xlsio.Workbook();
    final xlsio.Worksheet sheet = workbook.worksheets[0];
    
    // Headers
    sheet.getRangeByIndex(1, 1).setText('Employee');
    sheet.getRangeByIndex(1, 2).setText('Date');
    sheet.getRangeByIndex(1, 3).setText('Clock In');
    sheet.getRangeByIndex(1, 4).setText('Clock Out');
    sheet.getRangeByIndex(1, 5).setText('Status');
    sheet.getRangeByIndex(1, 6).setText('Hours');

    for (int i = 0; i < _reportData.length; i++) {
      final r = _reportData[i];
      final isLeave = r.status.toLowerCase() == 'leave' || r.status.toLowerCase() == 'on_leave';
      sheet.getRangeByIndex(i + 2, 1).setText(r.employeeName);
      sheet.getRangeByIndex(i + 2, 2).setDateTime(r.date);
      sheet.getRangeByIndex(i + 2, 3).setText(isLeave ? 'LEAVE' : (r.clockIn != null ? DateFormat('hh:mm a').format(r.clockIn!) : '—'));
      sheet.getRangeByIndex(i + 2, 4).setText(isLeave ? '—' : (r.clockOut != null ? DateFormat('hh:mm a').format(r.clockOut!) : '—'));
      sheet.getRangeByIndex(i + 2, 5).setText(r.status.toUpperCase());
      sheet.getRangeByIndex(i + 2, 6).setText(isLeave ? '—' : _calculateTotalHours(r.clockIn, r.clockOut));
    }

    final List<int> bytes = workbook.saveAsStream();
    workbook.dispose();

    await FileSaver.instance.saveFile(
      name: 'Attendance_Report_${DateFormat('yyyyMMdd').format(DateTime.now())}.xlsx',
      bytes: Uint8List.fromList(bytes),
      mimeType: MimeType.microsoftExcel,
    );
  }
}
