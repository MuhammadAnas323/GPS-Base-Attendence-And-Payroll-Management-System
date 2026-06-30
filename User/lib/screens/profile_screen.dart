import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import '../providers/auth_provider.dart';
import '../providers/user_provider.dart';
import '../providers/location_provider.dart';
import '../providers/leave_provider.dart';
import '../providers/shift_provider.dart';
import '../providers/salary_provider.dart';
import '../providers/chat_provider.dart';
import '../models/leave_model.dart';
import '../models/shift_model.dart';
import '../models/chat_model.dart';
import '../models/salary_config_model.dart';
import 'settings_screen.dart';
import 'location_detail_screen.dart';
import 'shift_detail_screen.dart';
import 'chat_room_screen.dart';
import 'messages_screen.dart';
import '../services/chat_service.dart';
import '../widgets/gradient_background.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isEditing = false;
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  File? _imageFile;
  bool _isUploading = false;

  final _leaveReasonController = TextEditingController();
  DateTime? _leaveStartDate;
  DateTime? _leaveEndDate;

  bool _leavesFetched = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_leavesFetched) {
      final authProv = context.read<AuthProvider>();
      final userProv = context.watch<UserProvider>();
      final shiftProv = context.read<ShiftProvider>();
      final chatProv = context.read<ChatProvider>();

      if (authProv.user != null) {
        if (!_leavesFetched) {
          context.read<LeaveProvider>().fetchLeaves(authProv.user!.uid);
          chatProv.listenToChats(authProv.user!.uid);
          _leavesFetched = true;
        }
        
        if (userProv.userData?.shiftId != null) {
          shiftProv.listenToCurrentShift(userProv.userData!.shiftId!);
        }
      }
    }
  }

  // ── Photo handling ─────────────────────────────────────────────────────────
  Future<void> _showImageSourceActionSheet() async {
    final userProv = context.read<UserProvider>();
    final hasExistingPhoto =
        userProv.userData?.imageUrl != null || _imageFile != null;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: Colors.blueAccent),
                title: const Text('Gallery',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined,
                    color: Colors.blueAccent),
                title: const Text('Camera',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickImage(ImageSource.camera);
                },
              ),
              if (hasExistingPhoto)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text('Remove Photo',
                      style: TextStyle(
                          color: Colors.red, fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.of(context).pop();
                    _removePhoto();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _removePhoto() async {
    final authProv = context.read<AuthProvider>();
    final userProv = context.read<UserProvider>();
    setState(() => _isUploading = true);
    await userProv.removeProfilePhoto(authProv.user!.uid);
    setState(() {
      _imageFile = null;
      _isUploading = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Photo removed'), backgroundColor: Colors.black87));
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile =
        await ImagePicker().pickImage(source: source, imageQuality: 50);
    if (pickedFile != null) {
      setState(() => _imageFile = File(pickedFile.path));
    }
  }

  Future<Map<String, String>> _uploadImage(String userId) async {
    if (_imageFile == null) throw Exception('No image selected');
    final fileName =
        'profile_${userId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final storage = Supabase.instance.client.storage.from('Bucket3');
    await storage.upload(fileName, _imageFile!);
    final publicUrl = storage.getPublicUrl(fileName);
    return {'url': publicUrl, 'path': fileName};
  }

  void _saveProfile() async {
    final authProv = context.read<AuthProvider>();
    final userProv = context.read<UserProvider>();
    setState(() => _isUploading = true);
    String? photoUrl;
    String? imagePath;
    try {
      if (_imageFile != null) {
        final uploadResult = await _uploadImage(authProv.user!.uid);
        photoUrl = uploadResult['url'];
        imagePath = uploadResult['path'];
      }
      await userProv.updateProfileData(
        authProv.user!.uid,
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        photoUrl: photoUrl,
        imagePath: imagePath,
      );
      setState(() {
        _isUploading = false;
        _isEditing = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: Colors.green));
      }
    } catch (e) {
      setState(() => _isUploading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red));
      }
    }
  }

  // ── Leave Submission ───────────────────────────────────────────────────────
  Future<void> _selectLeaveDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
            colorScheme:
                const ColorScheme.light(primary: Colors.blueAccent)),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _leaveStartDate = picked.start;
        _leaveEndDate = picked.end;
      });
    }
  }

  void _submitLeaveRequest() async {
    if (_leaveStartDate == null ||
        _leaveEndDate == null ||
        _leaveReasonController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please fill all leave fields'),
          backgroundColor: Colors.orange));
      return;
    }
    final authProv = context.read<AuthProvider>();
    final leaveProv = context.read<LeaveProvider>();
    bool success = await leaveProv.applyLeave(
      userId: authProv.user!.uid,
      startDate: _leaveStartDate!,
      endDate: _leaveEndDate!,
      reason: _leaveReasonController.text.trim(),
    );
    if (success && mounted) {
      _leaveReasonController.clear();
      setState(() {
        _leaveStartDate = null;
        _leaveEndDate = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Leave request submitted'),
          backgroundColor: Colors.green));
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(leaveProv.errorMessage ?? 'Failed to submit request'),
          backgroundColor: Colors.red));
    }
  }

  // ── Leave Edit Dialog ──────────────────────────────────────────────────────
  void _showEditLeaveDialog(LeaveModel leave) {
    final reasonCtrl = TextEditingController(text: leave.reason);
    DateTime startDate = leave.startDate;
    DateTime endDate = leave.endDate;
    final authProv = context.read<AuthProvider>();
    final leaveProv = context.read<LeaveProvider>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Edit Leave Request',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () async {
                  final DateTimeRange? picked = await showDateRangePicker(
                    context: ctx,
                    firstDate: DateTime.now().subtract(const Duration(days: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    initialDateRange:
                        DateTimeRange(start: startDate, end: endDate),
                    builder: (context, child) => Theme(
                      data: ThemeData.light().copyWith(
                          colorScheme: const ColorScheme.light(
                              primary: Colors.blueAccent)),
                      child: child!,
                    ),
                  );
                  if (picked != null) {
                    setDialogState(() {
                      startDate = picked.start;
                      endDate = picked.end;
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 18, color: Colors.blueAccent),
                      const SizedBox(width: 10),
                      Text(
                        '${DateFormat('d MMM').format(startDate)} – ${DateFormat('d MMM yyyy').format(endDate)}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'Reason for leave...',
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.all(12),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10))),
              onPressed: () async {
                Navigator.pop(ctx);
                await leaveProv.updateLeave(
                  authProv.user!.uid,
                  leave.id!,
                  startDate: startDate,
                  endDate: endDate,
                  reason: reasonCtrl.text.trim(),
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Leave updated'),
                      backgroundColor: Colors.green));
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteLeave(LeaveModel leave) {
    final authProv = context.read<AuthProvider>();
    final leaveProv = context.read<LeaveProvider>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cancel Leave?',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to cancel this leave request?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('No')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            onPressed: () async {
              Navigator.pop(ctx);
              await leaveProv.deleteLeave(authProv.user!.uid, leave.id!);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Leave request cancelled'),
                    backgroundColor: Colors.red));
              }
            },
            child: const Text('Cancel Leave'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProv = context.watch<UserProvider>();
    final locationProv = context.watch<LocationProvider>();
    final leaveProv = context.watch<LeaveProvider>();
    final salaryProv = context.watch<SalaryProvider>();
    final shiftProv = context.watch<ShiftProvider>();

    if (userProv.isLoading && userProv.userData == null) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }

    final user = userProv.userData;

    if (!_isEditing && user != null) {
      _nameController.text = user.fullName;
      _emailController.text = user.email;
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black87,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => Get.to(() => const SettingsScreen()),
        ),
        actions: [
          if (!_isEditing)
            IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => setState(() => _isEditing = true))
        ],
      ),
      extendBodyBehindAppBar: true,
      body: GradientBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 100, 20, 100),
          child: Column(
            children: [
              // ── Avatar ──────────────────────────────────────────────────
              GestureDetector(
                onTap: _isEditing ? _showImageSourceActionSheet : null,
                child: Stack(
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withValues(alpha: 0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          )
                        ],
                      ),
                      child: ClipOval(
                        child: _imageFile != null
                            ? Image.file(_imageFile!,
                                fit: BoxFit.cover, width: 120, height: 120)
                            : (user?.imageUrl != null &&
                                    user!.imageUrl!.isNotEmpty)
                                ? Image.network(
                                    user.imageUrl!,
                                    fit: BoxFit.cover,
                                    width: 120,
                                    height: 120,
                                    loadingBuilder:
                                        (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return const Center(
                                          child: CircularProgressIndicator());
                                    },
                                    errorBuilder: (context, error, stack) =>
                                        const Icon(Icons.person_outline,
                                            size: 60,
                                            color: Colors.blueAccent),
                                  )
                                : const Icon(Icons.person_outline,
                                    size: 60, color: Colors.blueAccent),
                      ),
                    ),
                    if (_isEditing)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                              color: Colors.blueAccent,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white, width: 2)),
                          child: const Icon(Icons.camera_alt,
                              color: Colors.white, size: 20),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (_isUploading) const CircularProgressIndicator(),
              if (!_isUploading) ...[
                if (_isEditing) ...[
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        TextField(
                          controller: _nameController,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                          decoration: InputDecoration(
                            labelText: 'Full Name',
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _emailController,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                          decoration: InputDecoration(
                            labelText: 'Email',
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none),
                          ),
                          keyboardType: TextInputType.emailAddress,
                        ),
                      ],
                    ),
                  )
                ] else ...[
                  Text(user?.fullName ?? 'N/A',
                      style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87)),
                  const SizedBox(height: 4),
                  Text(user?.email ?? 'N/A',
                      style: TextStyle(
                          color: Colors.grey.shade700, fontSize: 15)),
                ],
              ],
              const SizedBox(height: 30),

              // ── Info Card ─────────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.5), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 20,
                        offset: const Offset(0, 10))
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Column(
                      children: [
                        _infoTile(Icons.work_outline, 'Role',
                            user?.role ?? 'Employee'),
                        Divider(
                            height: 1,
                            color: Colors.grey.withValues(alpha: 0.2),
                            indent: 60),
                        // Location
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                                color: Colors.blue.withValues(alpha: 0.1),
                                shape: BoxShape.circle),
                            child: const Icon(Icons.location_on_outlined,
                                color: Colors.blueAccent, size: 22),
                          ),
                          title: Text('Assigned Location',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w600)),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              locationProv.assignedLocation?.name ??
                                  (locationProv.isLoading
                                      ? 'Loading...'
                                      : 'No location assigned'),
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blueAccent),
                            ),
                          ),
                          trailing: locationProv.assignedLocation != null
                              ? Icon(Icons.chevron_right,
                                  color: Colors.grey.shade400)
                              : null,
                          onTap: locationProv.assignedLocation != null
                              ? () => Get.to(() => LocationDetailScreen(
                                    location: locationProv.assignedLocation!,
                                  ))
                              : null,
                        ),
                        Divider(
                            height: 1,
                            color: Colors.grey.withValues(alpha: 0.2),
                            indent: 60),
                        // Shift
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.1),
                                shape: BoxShape.circle),
                            child: const Icon(Icons.access_time_outlined,
                                color: Colors.orangeAccent, size: 22),
                          ),
                          title: Text('Current Shift',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w600)),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              shiftProv.currentShift != null
                                  ? "${shiftProv.currentShift!.name} (${shiftProv.currentShift!.startTime} - ${shiftProv.currentShift!.endTime})"
                                  : (userProv.isLoading
                                      ? 'Loading...'
                                      : 'No shift assigned'),
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orangeAccent),
                            ),
                          ),
                          trailing: shiftProv.currentShift != null
                              ? Icon(Icons.chevron_right,
                                  color: Colors.grey.shade400)
                              : null,
                          onTap: shiftProv.currentShift != null
                              ? () => Get.to(() => ShiftDetailScreen(
                                    shift: shiftProv.currentShift!,
                                    assignedUsersCount: userProv.assignedUsersCount,
                                  ))
                              : null,
                        ),
                        Divider(
                            height: 1,
                            color: Colors.grey.withValues(alpha: 0.2),
                            indent: 60),
                        // Shift Timing — fetched from `shifts` Firestore collection
                        _infoTile(
                          Icons.schedule,
                          'Shift Timing (${shiftProv.currentShift?.name ?? userProv.shiftName})',
                          '${shiftProv.currentShift?.startTime ?? userProv.shiftStart}  –  ${shiftProv.currentShift?.endTime ?? userProv.shiftEnd}',
                        ),
                        Divider(
                            height: 1,
                            color: Colors.grey.withValues(alpha: 0.2),
                            indent: 60),
                        _infoTile(Icons.phone_android, 'Device Bound ID',
                            user?.deviceId ?? 'N/A'),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // ── Request Leave ─────────────────────────────────────────────
              Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Request Leave',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87)),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.5),
                            width: 1.5),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 20,
                              offset: const Offset(0, 10))
                        ],
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            onTap: _selectLeaveDateRange,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(12)),
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_today_outlined,
                                      size: 20, color: Colors.blueAccent),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      (_leaveStartDate != null &&
                                              _leaveEndDate != null)
                                          ? '${DateFormat('d MMM').format(_leaveStartDate!)} – ${DateFormat('d MMM, yyyy').format(_leaveEndDate!)}'
                                          : 'Select Leave Dates',
                                      style: TextStyle(
                                          color: (_leaveStartDate != null)
                                              ? Colors.black87
                                              : Colors.grey.shade600,
                                          fontSize: 14),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _leaveReasonController,
                            decoration: InputDecoration(
                              hintText: 'Reason for leave...',
                              filled: true,
                              fillColor: Colors.grey.shade100,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none),
                              contentPadding: const EdgeInsets.all(12),
                            ),
                            maxLines: 2,
                          ),
                          const SizedBox(height: 15),
                          ElevatedButton(
                            onPressed: leaveProv.isLoading
                                ? null
                                : _submitLeaveRequest,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blueAccent,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            child: leaveProv.isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2))
                                : const Text('Submit Request',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),


              // ── Leave Section ──────────────────────────────────────────
              if (leaveProv.leaves.isNotEmpty) ...[
                const SizedBox(height: 32),
                const Text('Recent Leave Requests',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87)),
                const SizedBox(height: 12),
                ...leaveProv.leaves
                    .take(3)
                    .map((leave) => _buildLeaveCard(leave)),
              ],

              const SizedBox(height: 32),
              _buildChatSection(),
              
              const SizedBox(height: 32),

              if (_isEditing)
                ElevatedButton.icon(
                  onPressed: _isUploading ? null : _saveProfile,
                  icon: const Icon(Icons.save_outlined),
                  label: _isUploading
                      ? const Text('Saving...')
                      : const Text('Save Profile'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 5,
                    shadowColor: Colors.blueAccent.withValues(alpha: 0.4),
                    textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Leave Card ────────────────────────────────────────────────────────────
  Widget _buildLeaveCard(LeaveModel leave) {
    final isPending = leave.status.toLowerCase() == 'pending';
    final isApproved = leave.status.toLowerCase() == 'approved';
    final statusColor = isApproved
        ? Colors.green
        : (leave.status.toLowerCase() == 'rejected'
            ? Colors.red
            : Colors.orange);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status bar
          Container(
            width: 4,
            height: 70,
            margin: const EdgeInsets.only(right: 14),
            decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(4)),
          ),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${DateFormat('d MMM, yyyy').format(leave.startDate)}  →  ${DateFormat('d MMM, yyyy').format(leave.endDate)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Colors.black87),
                      ),
                    ),
                    // Status badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: statusColor.withValues(alpha: 0.4))),
                      child: Text(leave.status,
                          style: TextStyle(
                              color: statusColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(leave.reason,
                    style: TextStyle(
                        color: Colors.grey.shade700, fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(
                    'Applied: ${DateFormat('d MMM, yyyy').format(leave.appliedAt)}',
                    style: TextStyle(
                        color: Colors.grey.shade500, fontSize: 11)),
              ],
            ),
          ),
          // Action buttons (only for Pending)
          if (isPending && leave.id != null) ...[
            const SizedBox(width: 8),
            Column(
              children: [
                IconButton(
                  icon:
                      const Icon(Icons.edit_outlined, color: Colors.blueAccent, size: 20),
                  tooltip: 'Edit',
                  onPressed: () => _showEditLeaveDialog(leave),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(6),
                ),
                const SizedBox(height: 4),
                IconButton(
                  icon: const Icon(Icons.cancel_outlined,
                      color: Colors.red, size: 20),
                  tooltip: 'Cancel',
                  onPressed: () => _confirmDeleteLeave(leave),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(6),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChatSection() {
    return Container(
      margin: const EdgeInsets.only(top: 32),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 1.5),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.blueAccent),
        ),
        title: const Text('My Messages',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: const Text('View your active conversations'),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () => Get.to(() => const MessagesScreen()),
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.1),
            shape: BoxShape.circle),
        child: Icon(icon, color: Colors.blueAccent, size: 22),
      ),
      title: Text(label,
          style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w600)),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(value,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.black87)),
      ),
    );
  }
}
