import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/constants/app_colors.dart';
import '../widgets/custom_avatar.dart';

class TopBar extends StatelessWidget {
  const TopBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          const Text(
            'Admin Dashboard',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.notifications_none_outlined),
            onPressed: () {},
          ),
          const SizedBox(width: 16),
          // Use Consumer here for reactive photo/name updates
          Consumer<AuthProvider>(
            builder: (context, authProvider, _) {
              final admin = authProvider.currentAdmin;
              return Row(
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        admin?.name ?? 'Admin',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        admin?.email ?? '',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  CustomAvatar(
                    imageUrl: admin?.photoUrl,
                    name: admin?.name ?? 'Admin',
                    radius: 18,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
