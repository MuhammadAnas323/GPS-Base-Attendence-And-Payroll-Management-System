import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/employee_provider.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/leave_provider.dart';
import '../../models/attendance_model.dart';
import '../../models/employee_model.dart';
import '../widgets/custom_avatar.dart';
import '../../providers/navigation_provider.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AttendanceProvider>(
      builder: (context, attProvider, child) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isSmallScreen = constraints.maxWidth < 900;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (attProvider.error != null)
                    _buildErrorWidget(attProvider.error!),
                  _buildHeader(),
                  const SizedBox(height: 24),
                  _buildStatsGrid(),
                  const SizedBox(height: 24),
                  if (isSmallScreen) ...[
                    _buildAttendanceChart(),
                    const SizedBox(height: 24),
                    _buildRecentActivity(),
                  ] else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: _buildAttendanceChart()),
                        const SizedBox(width: 24),
                        Expanded(flex: 2, child: _buildRecentActivity()),
                      ],
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildErrorWidget(String error) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(color: AppColors.error.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error),
          const SizedBox(width: 12),
          Expanded(child: Text(error, style: const TextStyle(color: AppColors.error))),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Overview',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        Text(
          'Real-time metrics for today ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildStatsGrid() {
    return Consumer3<EmployeeProvider, AttendanceProvider, LeaveProvider>(
      builder: (context, empProvider, attProvider, leaveProvider, _) {
        final totalEmployees = empProvider.totalCount;
        final present = attProvider.presentCount;
        final lateArrivals = attProvider.lateCount;
        final onLeave = attProvider.todayOnLeaveCount;
        
        final absentees = (totalEmployees - present - onLeave).clamp(0, totalEmployees);

        return Consumer<NavigationProvider>(
          builder: (context, navProvider, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount = constraints.maxWidth < 600 ? 2 : (constraints.maxWidth < 1100 ? 3 : 5);
                return GridView.count(
                  crossAxisCount: crossAxisCount,
                  shrinkWrap: true,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: constraints.maxWidth < 600 ? 2.5 : 2,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildStatCard('Total Employees', '$totalEmployees', Icons.people, AppColors.primary, () => navProvider.navigateToAttendance(filter: 'All')),
                    _buildStatCard('Present Today', '$present', Icons.check_circle, AppColors.success, () => navProvider.navigateToAttendance(filter: 'Present')),
                    _buildStatCard('Late Arrivals', '$lateArrivals', Icons.access_time, AppColors.warning, () => navProvider.navigateToAttendance(filter: 'Late')),
                    _buildStatCard('On Leave Today', '$onLeave', Icons.event_note, AppColors.info, () => navProvider.setSelectedIndex(4)), // Navigate to Leave Management
                    _buildStatCard('Absentees', '$absentees', Icons.cancel, AppColors.error, () => navProvider.navigateToAttendance(filter: 'Absent')),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                  Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAttendanceChart() {
    return Consumer2<AttendanceProvider, EmployeeProvider>(
      builder: (context, attProvider, empProvider, _) {
        final totalEmployees = empProvider.totalCount;
        final weeklyTrend = attProvider.getWeeklyTrend(totalEmployees);
        
        final spots = weeklyTrend.entries.toList();

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Attendance Trends (Last 7 Days)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text('Attendance percentage base on total employees', style: TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
                if (attProvider.error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text('Error: ${attProvider.error}', style: const TextStyle(color: AppColors.error)),
                  ),
                const SizedBox(height: 32),
                SizedBox(
                  height: 300,
                  child: weeklyTrend.isEmpty 
                    ? const Center(child: Text('No attendance data for last 7 days', style: TextStyle(color: AppColors.textSecondary)))
                    : BarChart(
                    BarChartData(
                      maxY: 100,
                      gridData: const FlGridData(show: true, drawVerticalLine: false),
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          // tooltipBgColor: AppColors.primary,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final data = spots[group.x.toInt()].value;
                            return BarTooltipItem(
                              '${spots[group.x.toInt()].key}\n',
                              const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              children: [
                                TextSpan(
                                  text: 'Present: ${data.presentCount}\nTotal: ${data.totalCount}\nPercentage: ${data.percentage.toStringAsFixed(1)}%',
                                  style: const TextStyle(color: Colors.white, fontSize: 12),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              if (value.toInt() < spots.length) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(spots[value.toInt()].key, style: const TextStyle(fontSize: 10)),
                                );
                              }
                              return const Text('');
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true, 
                            reservedSize: 40,
                            getTitlesWidget: (value, meta) => Text('${value.toInt()}%', style: const TextStyle(fontSize: 10)),
                          )
                        ),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: spots.asMap().entries.map((e) {
                        return BarChartGroupData(
                          x: e.key,
                          barRods: [
                            BarChartRodData(
                              toY: e.value.value.percentage, 
                              color: AppColors.primary, 
                              width: 16,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                            )
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRecentActivity() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Recent Clock-ins', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Consumer2<AttendanceProvider, EmployeeProvider>(
              builder: (context, attProvider, empProvider, _) {
                if (attProvider.isLoading || empProvider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                final attendances = attProvider.allAttendance;
                
                // Group by employeeId for today's activity
                // Filter for clock-ins that happened TODAY or just the most recent ones
                final Map<String, List<AttendanceModel>> grouped = {};
                for (var att in attendances) {
                  if (att.clockIn == null) continue;
                  grouped.putIfAbsent(att.employeeId, () => []).add(att);
                }

                final List<String> sortedUserIds = grouped.keys.toList()
                  ..sort((a, b) {
                    final aLast = grouped[a]!..sort((x, y) => y.clockIn!.compareTo(x.clockIn!));
                    final bLast = grouped[b]!..sort((x, y) => y.clockIn!.compareTo(x.clockIn!));
                    return bLast[0].clockIn!.compareTo(aLast[0].clockIn!);
                  });

                final toShowIds = sortedUserIds.take(5).toList();

                if (toShowIds.isEmpty) {
                  return const Text('No recent activity found.', style: TextStyle(color: AppColors.textSecondary));
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: toShowIds.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, index) {
                    final userId = toShowIds[index];
                    final userAtts = grouped[userId]!
                      ..sort((a, b) => b.clockIn!.compareTo(a.clockIn!));
                    final lastAtt = userAtts[0];
                    final timeStr = DateFormat('hh:mm a').format(lastAtt.clockIn!);
                    final timeAgo = _getTimeAgo(lastAtt.clockIn!);
                    final isLate = lastAtt.status.toLowerCase() == 'late';
                    final attendanceCount = userAtts.length;
                    
                    final employee = empProvider.employees.firstWhere(
                      (e) => e.id == userId,
                      orElse: () => EmployeeModel(
                        id: userId, 
                        name: lastAtt.employeeName, 
                        email: '', 
                        role: '',
                        joinedAt: DateTime.now(),
                        department: '',
                        designation: '',
                        isActive: true,
                        assignedShiftIds: [],
                        assignedLocationIds: []
                      ),
                    );

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CustomAvatar(
                        imageUrl: employee.photoUrl,
                        name: employee.name,
                        radius: 18,
                      ),
                      title: Text(employee.name),
                      subtitle: Text(attendanceCount > 1 
                        ? '$timeAgo ($attendanceCount clock-ins)' 
                        : 'Clocked in at $timeStr • $timeAgo'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: (isLate ? AppColors.warning : AppColors.success).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              isLate ? 'Late' : 'On Time', 
                              style: TextStyle(
                                color: isLate ? AppColors.warning : AppColors.success, 
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              )
                            ),
                          ),
                          if (attendanceCount > 1) ...[
                            const SizedBox(width: 8),
                            const Icon(Icons.chevron_right, size: 16),
                          ],
                        ],
                      ),
                      onTap: () {
                        if (attendanceCount > 1) {
                          _showUserAttendanceDetail(context, employee, userAtts);
                        }
                      },
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showUserAttendanceDetail(BuildContext context, EmployeeModel employee, List<AttendanceModel> attendances) {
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
                  Text(employee.department, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 450,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Divider(),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
                child: ListView.separated(
                  shrinkWrap: true,
                  separatorBuilder: (_, __) => const Divider(),
                  itemCount: attendances.length,
                  itemBuilder: (context, index) {
                    final att = attendances[index];
                    final dateStr = DateFormat('MMM dd, yyyy').format(att.date);
                    final inTime = att.clockIn != null ? DateFormat('hh:mm a').format(att.clockIn!) : '--:--';
                    final outTime = att.clockOut != null ? DateFormat('hh:mm a').format(att.clockOut!) : '--:--';
                    final isLate = att.status.toLowerCase() == 'late';

                    return ListTile(
                      title: Text(dateStr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      subtitle: Text('In: $inTime  •  Out: $outTime', style: const TextStyle(fontSize: 11)),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: (isLate ? AppColors.warning : AppColors.success).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isLate ? 'Late' : 'On Time',
                          style: TextStyle(
                            color: isLate ? AppColors.warning : AppColors.success,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return DateFormat('MMM dd').format(dateTime);
  }
}
