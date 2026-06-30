import 'package:flutter/material.dart';
import '../models/shift_model.dart';

class ShiftDetailScreen extends StatelessWidget {
  final ShiftModel shift;
  final int assignedUsersCount;

  const ShiftDetailScreen({
    super.key,
    required this.shift,
    this.assignedUsersCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(shift.name),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailCard(
              context,
              icon: Icons.access_time_filled,
              title: "Timing",
              subtitle: "${shift.startTime} - ${shift.endTime}",
              color: Colors.blue,
            ),
            const SizedBox(height: 16),
            _buildDetailCard(
              context,
              icon: Icons.timer,
              title: "Grace Period",
              subtitle: "${shift.gracePeriod ?? 0} Minutes",
              color: Colors.orange,
            ),
            const SizedBox(height: 16),
            _buildDetailCard(
              context,
              icon: Icons.group,
              title: "Assigned Users",
              subtitle: "$assignedUsersCount Employees",
              color: Colors.purple,
            ),
            const SizedBox(height: 24),
            if (shift.latitude != null && shift.longitude != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Work Area Coordinates",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Text("Latitude: ${shift.latitude}"),
                    Text("Longitude: ${shift.longitude}"),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
