import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/constants/app_colors.dart';

class Sidebar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemSelected;

  const Sidebar({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  static const double sidebarWidth = 208; // 20% smaller than original 260

  static const List<_SidebarItem> _items = [
    _SidebarItem(0, Icons.dashboard_outlined, 'Dashboard'),
    _SidebarItem(1, Icons.people_outline, 'Employees'),
    _SidebarItem(3, Icons.how_to_reg_outlined, 'Attendance'),
    _SidebarItem(4, Icons.event_note_outlined, 'Leave Management'),
    _SidebarItem(5, Icons.bar_chart_outlined, 'Reports'),
    _SidebarItem(6, Icons.access_time, 'Shift & Salary'),
    _SidebarItem(7, Icons.chat_outlined, 'Chat'),
    _SidebarItem(8, Icons.manage_accounts_outlined, 'User Management'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: sidebarWidth,
      color: const Color(0xFF0747A6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Logo area ──
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.location_on, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 8),
                const Text(
                  'LocAttend',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // ── Nav items (fixed, not scrollable) ──
          ..._items.where((item) {
            final auth = Provider.of<AuthProvider>(context, listen: false);
            final user = auth.currentAdmin;
            if (user == null) return false;

            if (user.isAdmin) return true; // Admins see everything

            if (user.isManager) {
              // Managers see specific sections
              return [0, 1, 3, 4, 5, 7, 8].contains(item.index); 
              // Dashboard(0), Employees(1), Attendance(3), Leaves(4), Reports(5), Chat(7), Profile(8)
            }

            // Regular employees see limited sections
            return [0, 3, 4, 7, 8].contains(item.index);
            // Dashboard(0), Attendance(3), Leaves(4), Chat(7), Profile(8)
          }).map((item) => _NavItem(
                item: item,
                isSelected: selectedIndex == item.index,
                onTap: () => onItemSelected(item.index),
              )),
          const Spacer(),
          const Divider(color: Colors.white24, indent: 12, endIndent: 12),
          // ── Logout ──
          _LogoutButton(),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _SidebarItem {
  final int index;
  final IconData icon;
  final String label;
  const _SidebarItem(this.index, this.icon, this.label);
}

/// Animated nav item with selection indicator
class _NavItem extends StatelessWidget {
  final _SidebarItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({required this.item, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: isSelected ? Colors.white.withOpacity(0.18) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                // Animated indicator bar
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 3,
                  height: 18,
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(item.icon, color: isSelected ? Colors.white : Colors.white60, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.white60,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Provider.of<AuthProvider>(context, listen: false).logout(),
          borderRadius: BorderRadius.circular(8),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 21, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.logout, color: Colors.white60, size: 18),
                SizedBox(width: 10),
                Text('Logout', style: TextStyle(color: Colors.white60, fontSize: 13)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
