import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import '../widgets/gradient_background.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _pushNotifications = true;
  bool _locationServices = true;
  bool _darkMode = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Settings & Support', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: context.theme.textTheme.bodyLarge?.color ?? Colors.black87,
      ),
      body: GradientBackground(
        child: ListView(
          padding: const EdgeInsets.only(top: 100, bottom: 40),
          children: [
            _buildSectionHeader('App Settings'),
            _buildSettingsCard(
              children: [
                _buildSwitchTile(Icons.notifications_active_outlined, 'Push Notifications', _pushNotifications, (val) {
                  setState(() => _pushNotifications = val);
                }),
                Divider(height: 1, indent: 60, color: Colors.grey.withValues(alpha: 0.2)),
                _buildSwitchTile(Icons.location_on_outlined, 'Location Services', _locationServices, (val) {
                  setState(() => _locationServices = val);
                }),
                Divider(height: 1, indent: 60, color: Colors.grey.withValues(alpha: 0.2)),
                _buildSwitchTile(Icons.dark_mode_outlined, 'Dark Mode', _darkMode, (val) {
                  setState(() {
                    _darkMode = val;
                    Get.changeTheme(val ? ThemeData.dark() : ThemeData.light());
                  });
                }),
              ],
            ),
            
            _buildSectionHeader('Account'),
            _buildSettingsCard(
              children: [
                _buildActionTile(Icons.lock_outline, 'Change Password', () {
                  _showSimpleDialog('Change Password', 'A password reset link will be sent to your registered email address. Do you want to proceed?', onConfirm: () async {
                    final authProv = context.read<AuthProvider>();
                    if (authProv.user?.email != null) {
                      await authProv.resetPassword(authProv.user!.email!);
                      if (context.mounted) {
                        Get.back();
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reset link sent!'), backgroundColor: Colors.green));
                      }
                    }
                  });
                }),
                Divider(height: 1, indent: 60, color: Colors.grey.withValues(alpha: 0.2)),
                _buildActionTile(Icons.language_outlined, 'Language', () {
                   _showSimpleDialog('Language', 'Language selection will be available in the next update.', isInfo: true);
                }, trailing: 'English'),
              ],
            ),
            
            _buildSectionHeader('Support'),
            _buildSettingsCard(
              children: [
                _buildActionTile(Icons.help_outline, 'Help Center', () {
                  _showSimpleDialog('Help Center', 'Please contact support at support@locattendance.com for any queries.', isInfo: true);
                }),
                Divider(height: 1, indent: 60, color: Colors.grey.withValues(alpha: 0.2)),
                _buildActionTile(Icons.info_outline, 'About App', () {
                  _showSimpleDialog('About App', 'LocAttendance App\nVersion: 1.0.0\n\nA modern attendance management solution.', isInfo: true);
                }),
                Divider(height: 1, indent: 60, color: Colors.grey.withValues(alpha: 0.2)),
                _buildActionTile(Icons.privacy_tip_outlined, 'Privacy Policy', () {
                  _showSimpleDialog('Privacy Policy', 'Your data is handled securely and privacy is our top priority.', isInfo: true);
                }),
              ],
            ),
            
            const SizedBox(height: 30),
            
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ElevatedButton.icon(
                onPressed: () async {
                  _showSimpleDialog('Logout', 'Are you sure you want to logout?', onConfirm: () async {
                    await context.read<AuthProvider>().signOut();
                    // AuthWrapper will handle navigation to LoginScreen
                    if (mounted) Get.back(); // Close dialog
                  });
                },
                icon: const Icon(Icons.logout),
                label: const Text('Logout', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.9),
                  foregroundColor: Colors.redAccent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  elevation: 5,
                  shadowColor: Colors.black.withValues(alpha: 0.1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
            
            
        const SizedBox(height: 40),
            
            const Center(
              child: Text(
                'LocAttendance Version 1.0.0',
                style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSimpleDialog(String title, String message, {VoidCallback? onConfirm, bool isInfo = false}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(isInfo ? 'OK' : 'Cancel', style: const TextStyle(color: Colors.grey))),
          if (!isInfo)
            ElevatedButton(
              onPressed: onConfirm,
              style: ElevatedButton.styleFrom(backgroundColor: title == 'Logout' ? Colors.redAccent : Colors.blueAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: Text(title, style: const TextStyle(color: Colors.white)),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: Colors.blue.shade800,
          fontWeight: FontWeight.bold,
          fontSize: 13,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSettingsCard({required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Column(
            children: children,
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchTile(IconData icon, String title, bool value, ValueChanged<bool> onChanged) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.1), shape: BoxShape.circle),
        child: Icon(icon, color: Colors.blueAccent, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: Colors.black87)),
      trailing: Switch(
        value: value, 
        onChanged: onChanged,
        activeColor: Colors.blueAccent,
        activeTrackColor: Colors.blue.withValues(alpha: 0.3),
      ),
    );
  }

  Widget _buildActionTile(IconData icon, String title, VoidCallback onTap, {String? trailing}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.1), shape: BoxShape.circle),
        child: Icon(icon, color: Colors.blueAccent, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: Colors.black87)),
      trailing: trailing != null
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(trailing, style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, color: Colors.grey.shade400),
              ],
            )
          : Icon(Icons.chevron_right, color: Colors.grey.shade400),
      onTap: onTap,
    );
  }
}
