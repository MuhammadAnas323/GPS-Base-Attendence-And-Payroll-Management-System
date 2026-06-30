import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../models/notification_model.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProv = context.read<AuthProvider>();
      context.read<NotificationProvider>().setupNotifications(authProv.user!.uid);
    });
  }

  @override
  Widget build(BuildContext context) {
    final notificationProv = context.watch<NotificationProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: _buildBody(notificationProv),
    );
  }

  Widget _buildBody(NotificationProvider notificationProv) {
    if (notificationProv.isLoading && notificationProv.notifications.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (notificationProv.notifications.isEmpty) {
      return const Center(child: Text('No notifications found.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: notificationProv.notifications.length,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (context, index) {
        final item = notificationProv.notifications[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: item.isRead ? Colors.grey : Colors.blue,
            child: const Icon(Icons.notifications, color: Colors.white),
          ),
          title: Text(item.title,
              style: TextStyle(
                  fontWeight: item.isRead ? FontWeight.normal : FontWeight.bold)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.body),
              const SizedBox(height: 5),
              Text(
                DateFormat('d MMM, HH:mm').format(item.timestamp),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        );
      },
    );
  }
}
