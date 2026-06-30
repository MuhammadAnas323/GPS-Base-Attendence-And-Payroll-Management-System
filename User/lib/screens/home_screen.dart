import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart' as custom_auth;
import '../providers/attendance_provider.dart';
import '../providers/user_provider.dart';
import '../providers/location_provider.dart';
import '../providers/payroll_provider.dart';
import '../providers/leave_provider.dart';
import '../providers/shift_provider.dart';
import '../providers/salary_provider.dart';
import '../providers/notification_provider.dart';
import 'history_screen.dart';
import 'payroll_screen.dart';
import 'profile_screen.dart';
import '../models/location_model.dart';
import '../widgets/gradient_background.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initProviders());
  }

  void _initProviders() {
    // 1. Get UID - Direct check from Firebase Auth to avoid race condition with AuthProvider
    String? uid = context.read<custom_auth.AuthProvider>().user?.uid;
    uid ??= FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      debugPrint('HOME_DEBUG: No UID found yet.');
      return;
    }

    debugPrint('HOME_DEBUG: Initializing providers for UID: $uid');

    final userProv = context.read<UserProvider>();
    final locationProv = context.read<LocationProvider>();
    final attendanceProv = context.read<AttendanceProvider>();
    final payrollProv = context.read<PayrollProvider>();
    final leaveProv = context.read<LeaveProvider>();
    final shiftProv = context.read<ShiftProvider>();
    final salaryProv = context.read<SalaryProvider>();
    final notificationProv = context.read<NotificationProvider>();

    userProv.listenToUser(uid);
    attendanceProv.listenToTodayAttendance(uid);
    attendanceProv.listenToHistory(uid);
    payrollProv.listenToPayroll(uid);
    leaveProv.fetchLeaves(uid);
    shiftProv.listenToShifts();
    salaryProv.listenToSalaryConfig(uid);
    attendanceProv.updateCurrentPosition();

    // After user data is available, start location and shift listeners
    final currentUid = uid; // uid is non-null here
    userProv.addListener(() {
      final ud = userProv.userData;
      if (ud != null) {
        locationProv.listenToLocation(
          currentUid,
          assignedLocationId: ud.assignedLocationId,
          email: ud.email,
        );
      }
      final sid = userProv.shiftId;
      if (sid != null) {
        shiftProv.listenToCurrentShift(sid);
      }
    });
    // Also trigger immediately if data already loaded
    final ud = userProv.userData;
    if (ud != null) {
      locationProv.listenToLocation(
        currentUid,
        assignedLocationId: ud.assignedLocationId,
        email: ud.email,
      );
    }
    final sid = userProv.shiftId;
    if (sid != null) {
      shiftProv.listenToCurrentShift(sid);
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          _DashboardTab(),
          HistoryScreen(),
          PayrollScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (i) => setState(() => _selectedIndex = i),
            backgroundColor: Colors.transparent,
            elevation: 0,
            indicatorColor: Colors.blue.withValues(alpha: 0.2),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home, color: Colors.blue),
                  label: 'Home'),
              NavigationDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(Icons.history, color: Colors.blue),
                  label: 'Attendance'),
              NavigationDestination(
                  icon: Icon(Icons.payments_outlined),
                  selectedIcon: Icon(Icons.payments, color: Colors.blue),
                  label: 'Payroll'),
              NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person, color: Colors.blue),
                  label: 'Profile'),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Dashboard Tab ──────────────────────────────────────────────────────────

class _DashboardTab extends StatelessWidget {
  const _DashboardTab();

  @override
  Widget build(BuildContext context) {
    final userProv = context.watch<UserProvider>();
    final locationProv = context.watch<LocationProvider>();
    final attendanceProv = context.watch<AttendanceProvider>();
    final authProv = context.watch<custom_auth.AuthProvider>();
    final shiftProv = context.watch<ShiftProvider>();

    final String userName = userProv.userData?.fullName ?? 'Not Available';
    final String email = userProv.userData?.email ?? 'Not Available';
    final String? photoUrl = userProv.userData?.imageUrl;
    final String todayDate =
        DateFormat('EEEE, d MMM yyyy').format(DateTime.now());

    // Prefer currentShift from ShiftProvider for real-time responsiveness
    final String shiftStart = shiftProv.currentShift?.startTime ?? userProv.shiftStart;
    final String shiftEnd = shiftProv.currentShift?.endTime ?? userProv.shiftEnd;
    final String shiftName = shiftProv.currentShift?.name ?? userProv.shiftName;

    debugPrint('HOME_BUILD: shiftName=$shiftName, start=$shiftStart, end=$shiftEnd');
    debugPrint('HOME_BUILD: shiftProv.currentShift is null? ${shiftProv.currentShift == null}');

    // isClockedIn is set immediately after clock in/out; synced from server via snapshot
    final bool isClockedIn = attendanceProv.isClockedIn;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 90,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: SizedBox(
                width: 56,
                height: 56,
                child: ClipOval(
                  child: (photoUrl != null && photoUrl.trim().isNotEmpty)
                      ? CachedNetworkImage(
                          key: ValueKey(photoUrl.trim()),
                          imageUrl: photoUrl.trim(),
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.blue.withValues(alpha: 0.1),
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.blue.withValues(alpha: 0.1),
                            child: const Icon(Icons.person,
                                size: 30, color: Colors.blue),
                          ),
                        )
                      : Container(
                          color: Colors.blue.withValues(alpha: 0.1),
                          child: const Icon(Icons.person,
                              size: 30, color: Colors.blue),
                        ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(userName,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87)),
                  Text(email,
                      style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ],
        ),
      ),
      extendBodyBehindAppBar: true,
      body: GradientBackground(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              screenWidth * 0.05, 120, screenWidth * 0.05, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(todayDate,
                  style: TextStyle(
                      color: Colors.blue.shade800,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 20),

              // Status Card
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.5), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
                            child: _statusItem(
                                'Clock In',
                                attendanceProv.todayAttendance?.clockIn != null
                                    ? DateFormat('HH:mm').format(
                                        attendanceProv.todayAttendance!.clockIn!)
                                    : '--:--',
                                Icons.login_rounded,
                                Colors.green)),
                        Container(
                            height: 50,
                            width: 1,
                            color: Colors.grey.withValues(alpha: 0.3)),
                        Expanded(
                            child: _statusItem(
                                'Clock Out',
                                attendanceProv.todayAttendance?.clockOut != null
                                    ? DateFormat('HH:mm').format(
                                        attendanceProv.todayAttendance!.clockOut!)
                                    : '--:--',
                                Icons.logout_rounded,
                                Colors.orange)),
                        Container(
                            height: 50,
                            width: 1,
                            color: Colors.grey.withValues(alpha: 0.3)),
                        Expanded(
                            child: _statusItem(
                                'Total Hrs',
                                '${attendanceProv.todayAttendance?.totalHours ?? 0}',
                                Icons.timer_rounded,
                                Colors.blue)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // Shift card
              Row(
                children: [
                  const Icon(Icons.access_time_filled, color: Colors.orange, size: 24),
                  const SizedBox(width: 8),
                  const Text('Active Shift',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87)),
                ],
              ),
              const SizedBox(height: 15),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    )
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.schedule, color: Colors.orange, size: 28),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(shiftName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.black87)),
                          const SizedBox(height: 4),
                          Text('$shiftStart - $shiftEnd',
                              style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // Location card
              Row(
                children: [
                  const Icon(Icons.location_on, color: Colors.blue, size: 24),
                  const SizedBox(width: 8),
                  const Text('Your Location',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87)),
                ],
              ),
              const SizedBox(height: 15),
              Container(
                height: 140,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    )
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(Icons.map,
                              size: 100,
                              color: Colors.blue.withValues(alpha: 0.1)),
                        ),
                      ),
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.map_rounded,
                                  color: Colors.blue, size: 30),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              locationProv.assignedLocation?.name ??
                                  (locationProv.isLoading
                                      ? 'Fetching location...'
                                      : 'No location assigned'),
                              style: const TextStyle(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),

              // Clock In / Out Button
              Center(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    double buttonSize = constraints.maxWidth * 0.5;
                    if (buttonSize > 180) buttonSize = 180;
                    final Color buttonColor =
                        isClockedIn ? Colors.redAccent : Colors.blueAccent;

                    return GestureDetector(
                      onTap: attendanceProv.isLoading
                          ? null
                          : () async {
                              final uid = authProv.user?.uid;
                              if (uid == null) return;
                              if (!isClockedIn) {
                                bool success =
                                    await attendanceProv.handleClockIn(
                                  userId: uid,
                                  targetLocation:
                                      locationProv.assignedLocation,
                                  shiftStartTime: shiftStart,
                                  shiftEndTime: shiftEnd,
                                );
                                
                                if (!success && context.mounted) {
                                  final error = attendanceProv.errorMessage ?? '';
                                  if (error.startsWith('TIMING_EARLY:')) {
                                    // Clean Info Message (No Red Banner)
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(error.split(':')[1]),
                                        backgroundColor: Colors.blue.shade700,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  } else if (error.startsWith('OVERTIME_REQUIRED:')) {
                                    // Show Overtime Dialog
                                    _showOvertimeDialog(context, uid, locationProv.assignedLocation);
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(error),
                                        backgroundColor: Colors.redAccent,
                                      ),
                                    );
                                  }
                                } else if (success && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Clocked in successfully!'),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                }
                              } else {
                                bool success =
                                    await attendanceProv.handleClockOut(
                                  userId: uid,
                                  status: 'Completed',
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(success
                                          ? 'Clocked out successfully!'
                                          : (attendanceProv.errorMessage ??
                                              'Clock out failed')),
                                      backgroundColor: success
                                          ? Colors.orange
                                          : Colors.redAccent,
                                    ),
                                  );
                                }
                              }
                            },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: buttonSize,
                        height: buttonSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              buttonColor.withValues(alpha: 0.7),
                              buttonColor,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: buttonColor.withValues(alpha: 0.4),
                              blurRadius: 20,
                              spreadRadius: 5,
                              offset: const Offset(0, 10),
                            ),
                            BoxShadow(
                              color: Colors.white.withValues(alpha: 0.5),
                              blurRadius: 10,
                              spreadRadius: -5,
                              offset: const Offset(-5, -5),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (attendanceProv.isLoading)
                              const CircularProgressIndicator(
                                  color: Colors.white)
                            else ...[
                              Icon(
                                isClockedIn
                                    ? Icons.stop_rounded
                                    : Icons.fingerprint,
                                size: buttonSize * 0.35,
                                color: Colors.white,
                              ),
                              SizedBox(height: buttonSize * 0.05),
                              Text(
                                isClockedIn ? 'Clock Out' : 'Clock In',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: buttonSize * 0.12,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ]
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              if (attendanceProv.errorMessage != null && 
                  !attendanceProv.errorMessage!.startsWith('TIMING_EARLY:') && 
                  !attendanceProv.errorMessage!.startsWith('OVERTIME_REQUIRED:'))
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline,
                              color: Colors.red, size: 18),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(attendanceProv.errorMessage!,
                                style: const TextStyle(
                                    color: Colors.red, fontSize: 13)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOvertimeDialog(BuildContext context, String uid, LocationModel? location) {
    final hoursController = TextEditingController();
    final minutesController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Overtime Request"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("How many hours would you like to work overtime?"),
            const SizedBox(height: 20),
            TextField(
              controller: hoursController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Overtime Hours",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: minutesController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Overtime Minutes",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              final hours = double.tryParse(hoursController.text) ?? 0.0;
              final minutes = double.tryParse(minutesController.text) ?? 0.0;
              
              Navigator.pop(ctx);
              
              final attendanceProv = context.read<AttendanceProvider>();
              bool success = await attendanceProv.submitOvertime(
                userId: uid,
                hours: hours,
                minutes: minutes,
                targetLocation: location,
              );
              
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? "Overtime saved successfully!" : "Failed to save overtime"),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            child: const Text("Submit"),
          ),
        ],
      ),
    );
  }

  Widget _statusItem(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.black87)),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
                fontWeight: FontWeight.w500)),
      ],
    );
  }
}
