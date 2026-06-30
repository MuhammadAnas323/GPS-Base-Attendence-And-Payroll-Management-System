import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../dashboard/dashboard_screen.dart';
import '../employees/employees_screen.dart';
import '../attendance/attendance_screen.dart';
import '../leaves/leaves_screen.dart';
import '../reports/reports_screen.dart';
import '../shift_salary/shift_salary_screen.dart';
import '../chat/chat_screen.dart';
import '../settings/profile_screen.dart';
import '../widgets/sidebar.dart';
import '../widgets/top_bar.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/auth_provider.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  final List<Widget> _screens = [
    const DashboardScreen(),
    const EmployeesScreen(),
    const SizedBox.shrink(), // Placeholder for Locations (Removed)
    const AttendanceScreen(),
    const LeavesScreen(),
    const ReportsScreen(),
    const ShiftSalaryScreen(),
    const ChatScreen(),
    const ProfileScreen(),
  ];

  Widget _buildContent(BuildContext context, int index) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.currentAdmin;
    if (user == null) return const Center(child: CircularProgressIndicator());

    if (user.isAdmin) return _screens[index];

    if (user.isManager) {
      if (![0, 1, 3, 4, 5, 7, 8].contains(index)) {
        return const Center(child: Text('Unauthorized Access'));
      }
    } else {
      if (![0, 3, 4, 7, 8].contains(index)) {
        return const Center(child: Text('Unauthorized Access'));
      }
    }
    return _screens[index];
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NavigationProvider>(
      builder: (context, navProvider, child) {
        final selectedIndex = navProvider.selectedIndex;
        
        return LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 1024;
            final isTablet = constraints.maxWidth >= 600 && constraints.maxWidth < 1024;
            final isWide = isDesktop || isTablet;

            final content = AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.02, 0),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: KeyedSubtree(
                key: ValueKey<int>(selectedIndex),
                child: _buildContent(context, selectedIndex),
              ),
            );

            if (isWide) {
              return Scaffold(
                body: Row(
                  children: [
                    Sidebar(
                      selectedIndex: selectedIndex,
                      onItemSelected: (index) => navProvider.setSelectedIndex(index),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          const TopBar(),
                          Expanded(child: content),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            } else {
              return Scaffold(
                drawer: Drawer(
                  width: Sidebar.sidebarWidth,
                  child: Sidebar(
                    selectedIndex: selectedIndex,
                    onItemSelected: (index) {
                      navProvider.setSelectedIndex(index);
                      Navigator.pop(context); // close drawer
                    },
                  ),
                ),
                body: Column(
                  children: [
                    const TopBar(),
                    Expanded(child: content),
                  ],
                ),
              );
            }
          },
        );
      },
    );
  }
}
