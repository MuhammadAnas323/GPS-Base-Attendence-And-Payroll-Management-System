import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/attendance_provider.dart';
import '../models/attendance_model.dart';
import '../widgets/gradient_background.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _HistoryContent();
  }
}

class _HistoryContent extends StatefulWidget {
  const _HistoryContent();

  @override
  State<_HistoryContent> createState() => _HistoryContentState();
}

class _HistoryContentState extends State<_HistoryContent> {
  DateTime _selectedMonth = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final attendanceProv = context.watch<AttendanceProvider>();
    final List<AttendanceModel> allRecords = attendanceProv.history;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance History',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black87,
      ),
      extendBodyBehindAppBar: true,
      body: GradientBackground(
        child: () {
          if (attendanceProv.isLoading && allRecords.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final monthRecords = allRecords
              .where((r) =>
                  r.date.month == _selectedMonth.month &&
                  r.date.year == _selectedMonth.year)
              .toList();

          final Map<String, List<AttendanceModel>> groupedRecords = {};
          for (var r in monthRecords) {
            String dateKey = DateFormat('yyyy-MM-dd').format(r.date);
            groupedRecords.putIfAbsent(dateKey, () => []).add(r);
          }
          final sortedDates = groupedRecords.keys.toList()
            ..sort((a, b) => b.compareTo(a));

          return Padding(
            padding: EdgeInsets.fromLTRB(
                screenWidth * 0.05, 100, screenWidth * 0.05, 10),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      _monthFilter(),
                      _summaryCard(monthRecords),
                      const SizedBox(height: 15),
                    ],
                  ),
                ),
                if (sortedDates.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(
                        'No attendance records found.',
                        style: TextStyle(
                            fontSize: 14, color: Colors.grey.shade600),
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final dateKey = sortedDates[index];
                        final daySessions = groupedRecords[dateKey]!;
                        return _dailyAttendanceTile(context, daySessions);
                      },
                      childCount: sortedDates.length,
                    ),
                  ),
                // Bottom padding
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          );
        }(),
      ),
    );
  }

  Widget _monthFilter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () => setState(() => _selectedMonth =
                DateTime(_selectedMonth.year, _selectedMonth.month - 1)),
            icon: const Icon(Icons.chevron_left,
                size: 24, color: Colors.blueAccent),
          ),
          Text(DateFormat('MMMM yyyy').format(_selectedMonth),
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87)),
          IconButton(
            onPressed: () => setState(() => _selectedMonth =
                DateTime(_selectedMonth.year, _selectedMonth.month + 1)),
            icon: const Icon(Icons.chevron_right,
                size: 24, color: Colors.blueAccent),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(List<AttendanceModel> records) {
    int presentCount =
        records.where((r) => r.status.toLowerCase() == 'present').length;
    int lateCount =
        records.where((r) => r.status.toLowerCase() == 'late').length;
    int absentCount =
        records.where((r) => r.status.toLowerCase() == 'absent').length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(24),
        border:
            Border.all(color: Colors.white.withValues(alpha: 0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 20,
              offset: const Offset(0, 10)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: IntrinsicHeight(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                    child: _summaryItem(
                        'Present', presentCount.toString(), Colors.green)),
                VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: Colors.grey.withValues(alpha: 0.3)),
                Expanded(
                    child: _summaryItem(
                        'Late', lateCount.toString(), Colors.orange)),
                VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: Colors.grey.withValues(alpha: 0.3)),
                Expanded(
                    child: _summaryItem(
                        'Absent', absentCount.toString(), Colors.red)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _summaryItem(String label, String value, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value,
              style: TextStyle(
                  color: color,
                  fontSize: 32,
                  fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label,
              style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  Widget _dailyAttendanceTile(
      BuildContext context, List<AttendanceModel> sessions) {
    if (sessions.isEmpty) return const SizedBox.shrink();
    final firstSession = sessions.first;
    final dayStatus = sessions.any((s) => s.status.toLowerCase() == 'late')
        ? 'Late'
        : (sessions.any((s) => s.status.toLowerCase() == 'present')
            ? 'Present'
            : sessions.first.status);
    double totalDayHours =
        sessions.fold(0.0, (sum, s) => sum + s.totalHours);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: ListTile(
        onTap: () => _showSessionDetails(context, sessions),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(DateFormat('EEE, d MMM').format(firstSession.date),
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('Working Hours: ${sessions.fold(0.0, (sum, s) => sum + s.dailyWorkingHours).toStringAsFixed(2)} hrs',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            Text('Overtime: ${sessions.fold(0.0, (sum, s) => sum + s.dailyOvertime).toStringAsFixed(2)} hrs',
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600, color: Colors.blueAccent)),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _getStatusColor(dayStatus).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: _getStatusColor(dayStatus).withValues(alpha: 0.5)),
              ),
              child: Text(dayStatus,
                  style: TextStyle(
                      color: _getStatusColor(dayStatus),
                      fontWeight: FontWeight.bold,
                      fontSize: 11)),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, size: 20, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  void _showSessionDetails(
      BuildContext context, List<AttendanceModel> sessions) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
            'Sessions for ${DateFormat('d MMM yyyy').format(sessions.first.date)}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: sessions.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (context, index) {
              final s = sessions[index];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Session ${sessions.length - index}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.blueAccent)),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getStatusColor(s.status)
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(s.status,
                              style: TextStyle(
                                  color: _getStatusColor(s.status),
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.login_rounded,
                            size: 14, color: Colors.green),
                        const SizedBox(width: 4),
                        Text(
                            'In: ${s.clockIn != null ? DateFormat('HH:mm').format(s.clockIn!) : '--:--'}',
                            style: const TextStyle(fontSize: 12)),
                        const SizedBox(width: 20),
                        const Icon(Icons.logout_rounded,
                            size: 14, color: Colors.orange),
                        const SizedBox(width: 4),
                        Text(
                            'Out: ${s.clockOut != null ? DateFormat('HH:mm').format(s.clockOut!) : '--:--'}',
                            style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Duration: ${s.totalHours} hrs',
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600)),
                  ],
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'present': return Colors.green;
      case 'late': return Colors.orange;
      case 'half-day': return Colors.blue;
      case 'absent': return Colors.red;
      default: return Colors.grey;
    }
  }
}
