import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../widgets/custom_avatar.dart';
import '../../core/constants/app_colors.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingImage = false;
  bool _isEditMode = false;

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final _supabase = Supabase.instance.client;

  static const String _supabaseBucket = 'Bucket3';

  @override
  void initState() {
    super.initState();
    _loadAdminProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAdminProfile() async {
    setState(() => _isLoading = true);
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return;

      // Also try to get name/email from Provider first
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.currentAdmin != null) {
        _nameCtrl.text = auth.currentAdmin!.name;
        _emailCtrl.text = auth.currentAdmin!.email;
      } else {
        // Fallback to Firestore if Provider data is unavailable
        var doc = await _firestore.collection('admins').doc(uid).get();
        if (!doc.exists) {
          doc = await _firestore.collection('admin').doc(uid).get();
        }
        if (doc.exists && mounted) {
          final data = doc.data()!;
          _nameCtrl.text = data['name'] ?? data['fullName'] ?? 'Not Available';
          _emailCtrl.text = data['email'] ?? _auth.currentUser?.email ?? 'Not Available';
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load profile: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name cannot be empty'), backgroundColor: AppColors.error),
      );
      return;
    }
    setState(() => _isSaving = true);
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return;

      final Map<String, dynamic> data = {
        'name': _nameCtrl.text.trim(),
        'fullName': _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
      };

      final docAdmins = await _firestore.collection('admins').doc(uid).get();
      final collectionName = docAdmins.exists ? 'admins' : 'admin';
      await _firestore.collection(collectionName).doc(uid).set(data, SetOptions(merge: true));

      if (mounted) {
        await Provider.of<AuthProvider>(context, listen: false).refreshCurrentAdmin();
        setState(() => _isEditMode = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _showImagePickerOptions() async {
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Select Photo Source', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
              title: const Text('Pick from Gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadImage(ImageSource.camera);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUploadImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source, imageQuality: 75);
    if (pickedFile == null) return;

    setState(() => _isUploadingImage = true);
    try {
      final bytes = await pickedFile.readAsBytes();
      final uid = _auth.currentUser?.uid;
      if (uid == null) return;

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final newPath = 'admin_${uid}_$timestamp.jpg';

      // Delete old photo if exists
      final oldPath = authProvider.currentAdmin?.photoPath;
      if (oldPath != null && oldPath.isNotEmpty) {
        try {
          await _supabase.storage.from(_supabaseBucket).remove([oldPath]);
        } catch (_) {}
      }

      // Upload new photo to Supabase
      await _supabase.storage.from(_supabaseBucket).uploadBinary(
        newPath,
        Uint8List.fromList(bytes),
        fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
      );

      // Get public URL with cache-busting param
      final publicUrl = _supabase.storage.from(_supabaseBucket).getPublicUrl(newPath);
      final bustUrl = '$publicUrl?v=$timestamp';
      debugPrint('DEBUG: Uploaded photo. URL=$bustUrl');

      // Save to Firestore
      final docAdmins = await _firestore.collection('admins').doc(uid).get();
      final collectionName = docAdmins.exists ? 'admins' : 'admin';
      await _firestore.collection(collectionName).doc(uid).set(
        {'photoUrl': bustUrl, 'photoPath': newPath},
        SetOptions(merge: true),
      );

      if (mounted) {
        // Instantly update UI via local state update in Provider
        authProvider.updatePhotoLocally(bustUrl, newPath);
        // Then also do a full refresh to ensure consistency
        await authProvider.refreshCurrentAdmin();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile picture updated!'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      debugPrint('DEBUG ERROR: Upload failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  Future<void> _deleteProfileImage() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Profile Picture'),
        content: const Text('Are you sure you want to permanently delete your profile picture?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.delete_forever, size: 18),
            label: const Text('Delete'),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _isUploadingImage = true);
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return;

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final photoPath = authProvider.currentAdmin?.photoPath;

      // Remove from Supabase
      if (photoPath != null && photoPath.isNotEmpty) {
        try {
          await _supabase.storage.from(_supabaseBucket).remove([photoPath]);
          debugPrint('DEBUG: Removed from Supabase: $photoPath');
        } catch (e) {
          debugPrint('DEBUG: Supabase remove error (non-fatal): $e');
        }
      }

      // Remove from Firestore (both collections to be safe)
      for (final col in ['admins', 'admin']) {
        try {
          final doc = await _firestore.collection(col).doc(uid).get();
          if (doc.exists) {
            await _firestore.collection(col).doc(uid).update({
              'photoUrl': FieldValue.delete(),
              'photoPath': FieldValue.delete(),
            });
            debugPrint('DEBUG: Cleared photo fields in $col/$uid');
          }
        } catch (_) {}
      }

      if (mounted) {
        // Instantly clear UI
        authProvider.clearPhotoLocally();
        // Then do full refresh
        await authProvider.refreshCurrentAdmin();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile picture deleted.'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting photo: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        final admin = authProvider.currentAdmin;

        return DefaultTabController(
          length: 2,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('User Management', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    Text('Manage admin profile and users', style: TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
                const SizedBox(height: 24),
                const TabBar(
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  indicatorColor: AppColors.primary,
                  tabs: [
                    Tab(text: 'Profile'),
                    Tab(text: 'Users'),
                  ],
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildProfileTab(admin),
                      _buildUsersTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileTab(dynamic admin) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!_isLoading)
                ElevatedButton.icon(
                  onPressed: () => setState(() => _isEditMode = !_isEditMode),
                  icon: Icon(_isEditMode ? Icons.close : Icons.edit_outlined),
                  label: Text(_isEditMode ? 'Cancel' : 'Edit Profile'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isEditMode ? AppColors.error.withOpacity(0.1) : AppColors.primary,
                    foregroundColor: _isEditMode ? AppColors.error : Colors.white,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 32),
          _isLoading
              ? const Center(child: Padding(padding: EdgeInsets.all(60), child: CircularProgressIndicator()))
              : _buildProfileCard(admin),
        ],
      ),
    );
  }

  Widget _buildProfileCard(dynamic admin) {
    final photoUrl = admin?.photoUrl as String?;
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Admin Information', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(
                  _isEditMode ? 'Update your profile details' : 'Your admin account details',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 28),

                // Avatar section
                Center(
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          // Avatar always shows from Provider state (Consumer is in build())
                          CustomAvatar(
                            radius: 60,
                            imageUrl: photoUrl,
                            name: admin?.name ?? 'Admin',
                          ),
                          if (_isUploadingImage)
                            Positioned.fill(
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.black45,
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: CircularProgressIndicator(color: Colors.white),
                                ),
                              ),
                            ),
                          if (!_isUploadingImage && _isEditMode)
                            Positioned(
                              bottom: 2,
                              right: 2,
                              child: GestureDetector(
                                onTap: _showImagePickerOptions,
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Upload / Delete button
                      if (_isEditMode)
                        hasPhoto
                            ? ElevatedButton.icon(
                                onPressed: _isUploadingImage ? null : _deleteProfileImage,
                                icon: const Icon(Icons.delete, size: 18),
                                label: const Text('Delete Photo'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.error,
                                  minimumSize: const Size(140, 40),
                                ),
                              )
                            : OutlinedButton.icon(
                                onPressed: _isUploadingImage ? null : _showImagePickerOptions,
                                icon: const Icon(Icons.upload, size: 18),
                                label: const Text('Upload Photo'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(140, 40),
                                ),
                              ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),
                const Divider(),
                const SizedBox(height: 20),

                _buildInfoField('Full Name', _nameCtrl, Icons.person_outline),
                const SizedBox(height: 20),
                _buildInfoField('Email Address', _emailCtrl, Icons.email_outlined),
                const SizedBox(height: 32),

                if (_isEditMode)
                  ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveProfile,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_isSaving ? 'Saving...' : 'Save Changes'),
                    style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoField(String label, TextEditingController controller, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 8),
        if (!_isEditMode)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: AppColors.textSecondary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(controller.text, style: const TextStyle(fontSize: 15, color: Colors.black87)),
                ),
              ],
            ),
          )
        else
          TextField(
            controller: controller,
            decoration: InputDecoration(hintText: 'Enter $label', prefixIcon: Icon(icon)),
          ),
      ],
    );
  }

  Widget _buildUsersTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            ElevatedButton.icon(
              onPressed: () => _showAddUserDialog(context),
              icon: const Icon(Icons.person_add_outlined),
              label: const Text('Add User'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('admins').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error loading users: ${snapshot.error}'));
              }
              
              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return const Center(child: Text('No admin users found', style: TextStyle(color: AppColors.textSecondary)));
              }

              return ListView.separated(
                itemCount: docs.length,
                separatorBuilder: (context, index) => const Divider(),
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final name = data['name'] ?? data['fullName'] ?? 'Unknown';
                  final email = data['email'] ?? 'No email';
                  final role = data['role']?.toString().toUpperCase() ?? 'ADMIN';
                  final isActive = data['isActive'] ?? true;
                  final photoUrl = data['photoUrl'];

                  return ListTile(
                    leading: CustomAvatar(imageUrl: photoUrl, name: name, radius: 24),
                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(email),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: role == 'ADMIN' ? AppColors.primary.withOpacity(0.1) : AppColors.secondary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        role,
                        style: TextStyle(
                          color: role == 'ADMIN' ? AppColors.primary : AppColors.secondary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showAddUserDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String selectedRole = 'Admin';
    bool _isSavingUser = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Add New User'),
              content: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline)),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: emailCtrl,
                        decoration: const InputDecoration(labelText: 'Email Address', prefixIcon: Icon(Icons.email_outlined)),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: passCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline)),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: selectedRole,
                        decoration: const InputDecoration(labelText: 'Role', prefixIcon: Icon(Icons.admin_panel_settings_outlined)),
                        items: ['Admin', 'Manager'].map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => selectedRole = val);
                        },
                      ),
                      const SizedBox(height: 16),
                      if (_isSavingUser)
                        const Center(child: CircularProgressIndicator())
                    ],
                  ),
                ),
              ),
              actions: [
                if (!_isSavingUser)
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                if (!_isSavingUser)
                  ElevatedButton(
                    onPressed: () async {
                      if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty || passCtrl.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields')));
                        return;
                      }
                      
                      setState(() => _isSavingUser = true);
                      try {
                        final authService = AuthService();
                        await authService.registerAdminWithoutLogout(
                          emailCtrl.text.trim(),
                          passCtrl.text.trim(),
                          nameCtrl.text.trim(),
                          selectedRole,
                        );
                        if (mounted && Navigator.canPop(context)) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User added successfully'), backgroundColor: AppColors.success));
                        }
                      } catch (e) {
                        setState(() => _isSavingUser = false);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error));
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                    child: const Text('Add User'),
                  ),
              ],
            );
          }
        );
      },
    );
  }
}
