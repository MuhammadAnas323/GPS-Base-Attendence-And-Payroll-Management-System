import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/leave_provider.dart';
import '../../providers/employee_provider.dart';
import '../../models/leave_request_model.dart';
import '../../models/employee_model.dart';
import '../widgets/custom_avatar.dart';

class LeavesScreen extends StatelessWidget {
  const LeavesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<LeaveProvider, EmployeeProvider>(
      builder: (context, leaveProvider, empProvider, _) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Leave Management', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const Text('Review and approve employee leave requests', style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 32),
              Expanded(
                child: DefaultTabController(
                  length: 3,
                  child: Column(
                    children: [
                      TabBar(
                        isScrollable: true,
                        labelColor: AppColors.primary,
                        unselectedLabelColor: AppColors.textSecondary,
                        indicatorColor: AppColors.primary,
                        indicatorWeight: 3,
                        indicatorSize: TabBarIndicatorSize.label,
                        tabs: [
                          _buildTab('Pending', leaveProvider.pendingLeaves.length, AppColors.warning),
                          _buildTab('Approved', leaveProvider.approvedLeaves.length, AppColors.success),
                          _buildTab('Rejected', leaveProvider.rejectedLeaves.length, AppColors.error),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Expanded(
                        child: TabBarView(
                          children: [
                            _buildLeaveList(context, leaveProvider.pendingLeaves, leaveProvider, empProvider),
                            _buildLeaveList(context, leaveProvider.approvedLeaves, leaveProvider, empProvider),
                            _buildLeaveList(context, leaveProvider.rejectedLeaves, leaveProvider, empProvider),
                          ],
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

  Widget _buildTab(String label, int count, Color color) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Text('$count', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaveList(BuildContext context, List<LeaveRequestModel> leaves, LeaveProvider leaveProvider, EmployeeProvider empProvider) {
    if (leaves.isEmpty) {
      return const Card(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.assignment_turned_in_outlined, size: 48, color: AppColors.textSecondary),
              SizedBox(height: 12),
              Text('No leave requests found in this category', style: TextStyle(color: AppColors.textSecondary)),
            ],
          ),
        ),
      );
    }

    // Group by employee to show combined view
    final Map<String, List<LeaveRequestModel>> byEmployee = {};
    for (final leave in leaves) {
      byEmployee.putIfAbsent(leave.employeeId, () => []).add(leave);
    }

    return ListView.separated(
      itemCount: byEmployee.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final empId = byEmployee.keys.toList()[index];
        final empLeaves = byEmployee[empId]!..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
        final latest = empLeaves.first;

        // Fetch real employee for photo
        final emp = empProvider.employees.firstWhere(
          (e) => e.id == empId,
          orElse: () => EmployeeModel(id: empId, name: latest.employeeName, email: '', role: '', joinedAt: DateTime.now(), department: '', designation: '', isActive: true, assignedShiftIds: [], assignedLocationIds: []),
        );

        final duration = latest.endDate.difference(latest.startDate).inDays + 1;
        final dateRange = '${DateFormat('MMM dd').format(latest.startDate)} – ${DateFormat('MMM dd, yyyy').format(latest.endDate)}';

        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _showLeaveHistory(context, emp, empLeaves, leaveProvider),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CustomAvatar(imageUrl: emp.photoUrl, name: emp.name, radius: 26),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(emp.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            if (empLeaves.length > 1) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text('${empLeaves.length} requests', style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          latest.leaveType.isNotEmpty ? '${latest.leaveType} • ${latest.reason}' : latest.reason,
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today, size: 13, color: AppColors.info),
                            const SizedBox(width: 6),
                            Text(dateRange, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.info.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text('$duration Day${duration > 1 ? 's' : ''}',
                                  style: const TextStyle(fontSize: 11, color: AppColors.info, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (latest.status.toLowerCase() == 'pending')
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ElevatedButton(
                          onPressed: () => _handleStatusUpdate(context, leaveProvider, latest, 'approved'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            minimumSize: const Size(80, 34),
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          child: const Text('Approve'),
                        ),
                        const SizedBox(height: 6),
                        OutlinedButton(
                          onPressed: () => _handleStatusUpdate(context, leaveProvider, latest, 'rejected'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            minimumSize: const Size(80, 34),
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          child: const Text('Reject'),
                        ),
                      ],
                    )
                  else if (latest.status.toLowerCase() == 'rejected')
                    OutlinedButton(
                      onPressed: () => _handleStatusUpdate(context, leaveProvider, latest, 'cancelled'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.textSecondary),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        minimumSize: const Size(80, 34),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                      child: const Text('Cancel'),
                    )
                  else
                    _buildStatusBadge(latest.status),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showLeaveHistory(BuildContext context, EmployeeModel emp, List<LeaveRequestModel> leaves, LeaveProvider leaveProvider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            CustomAvatar(imageUrl: emp.photoUrl, name: emp.name, radius: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(emp.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  Text('Leave History (${leaves.length} requests)', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 520,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.6),
            child: ListView.separated(
              shrinkWrap: true,
              separatorBuilder: (_, __) => const Divider(),
              itemCount: leaves.length,
              itemBuilder: (ctx, i) {
                final leave = leaves[i];
                final duration = leave.endDate.difference(leave.startDate).inDays + 1;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (leave.leaveType.isNotEmpty)
                              Container(
                                margin: const EdgeInsets.only(bottom: 4),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(leave.leaveType.toUpperCase(),
                                    style: const TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.bold)),
                              ),
                            Text(leave.reason, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            const SizedBox(height: 4),
                            Text(
                              '${DateFormat('MMM dd').format(leave.startDate)} – ${DateFormat('MMM dd, yyyy').format(leave.endDate)}  •  $duration day${duration > 1 ? 's' : ''}',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                            Text('Applied: ${DateFormat('MMM dd, yyyy').format(leave.requestedAt)}',
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _buildStatusBadge(leave.status),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'approved': color = AppColors.success; break;
      case 'rejected': color = AppColors.error; break;
      default: color = AppColors.warning;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(status.toUpperCase(), style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }

  Future<void> _handleStatusUpdate(BuildContext context, LeaveProvider provider, LeaveRequestModel leave, String status) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${status[0].toUpperCase()}${status.substring(1)} Leave'),
        content: Text('Are you sure you want to $status this leave request for ${leave.employeeName}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: status == 'approved' ? AppColors.success : AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: Text(status[0].toUpperCase() + status.substring(1)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await provider.updateLeaveStatus(leave.employeeId, leave.id, status);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Leave request $status successfully'),
              backgroundColor: status == 'approved' ? AppColors.success : AppColors.error,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to update: $e'), backgroundColor: AppColors.error),
          );
        }
      }
    }
  }
}
