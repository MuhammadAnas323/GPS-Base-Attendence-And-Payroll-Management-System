import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import '../models/attendance_model.dart';
import '../models/employee_model.dart';
import '../models/location_model.dart';
import '../models/shift_model.dart';
import '../models/salary_config_model.dart';
import '../models/leave_request_model.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SupabaseClient _supabase = Supabase.instance.client;

  static const String _bucketName = 'Bucket3';

  // NOTE: The mobile app stores employees in 'Employees' (capital E)
  static const String _employeesCollection = 'Employees';
  static const String _attendanceCollection = 'Attendance';
  static const String _locationsCollection = 'locations';

  // ────────────── Employees ──────────────
  Stream<List<EmployeeModel>> getEmployees() {
    return _firestore
        .collection(_employeesCollection)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => EmployeeModel.fromFirestore(doc))
            // Exclude admins — they are stored in the 'admins' collection
            .where((emp) => emp.role.toLowerCase() != 'admin')
            .toList());
  }

  Future<void> addEmployee(EmployeeModel employee) {
    return _firestore
        .collection(_employeesCollection)
        .doc(employee.id)
        .set(employee.toFirestore());
  }

  Future<void> updateEmployee(EmployeeModel employee) {
    return _firestore
        .collection(_employeesCollection)
        .doc(employee.id)
        .update(employee.toFirestore());
  }

  Future<void> toggleEmployeeStatus(String id, bool isActive) {
    return _firestore
        .collection(_employeesCollection)
        .doc(id)
        .update({'isActive': isActive});
  }

  Future<void> deleteEmployee(String id) async {
    // Also delete their subcollections if needed, but for now just the document
    await _firestore.collection(_employeesCollection).doc(id).delete();
    // Also cleanup salary config
    await _firestore.collection('salary_config').doc(id).delete();
  }

  // ────────────── Attendance ──────────────
  Stream<List<AttendanceModel>> getTodayAttendance() {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);

    return _firestore
        .collection(_attendanceCollection)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfToday))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endOfToday))
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => AttendanceModel.fromFirestore(doc)).toList());
  }

  Stream<List<AttendanceModel>> getAttendanceStream({
    String? employeeId,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    Query query = _firestore.collection(_attendanceCollection);

    if (employeeId != null && employeeId != 'all') {
      query = query.where(Filter.or(
        Filter('userId', isEqualTo: employeeId),
        Filter('employeeId', isEqualTo: employeeId),
        Filter('uId', isEqualTo: employeeId),
        Filter('uid', isEqualTo: employeeId),
      ));
    }

    if (startDate != null) {
      final startOfDay = DateTime(startDate.year, startDate.month, startDate.day);
      query = query.where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay));
    }

    if (endDate != null) {
      final endOfDay = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
      query = query.where('date', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay));
    }

    return query.snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => AttendanceModel.fromFirestore(doc)).toList());
  }

  Future<void> saveAttendance(AttendanceModel attendance) {
    return _firestore
        .collection(_attendanceCollection)
        .doc(attendance.id)
        .set(attendance.toFirestore());
  }

  // ────────────── Locations ──────────────
  Stream<List<LocationModel>> getLocations() {
    return _firestore
        .collection(_locationsCollection)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => LocationModel.fromFirestore(doc)).toList());
  }

  Future<void> addLocation(LocationModel location) {
    return _firestore
        .collection(_locationsCollection)
        .doc(location.id)
        .set(location.toFirestore());
  }

  Future<void> updateLocation(LocationModel location) {
    return _firestore
        .collection(_locationsCollection)
        .doc(location.id)
        .update(location.toFirestore());
  }

  Future<void> deleteLocation(String id) {
    return _firestore
        .collection(_locationsCollection)
        .doc(id)
        .delete();
  }

  // ────────────── Shifts ──────────────
  static const String _shiftsCollection = 'shifts';

  Stream<List<ShiftModel>> getShifts() {
    return _firestore
        .collection(_shiftsCollection)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => ShiftModel.fromFirestore(doc)).toList());
  }

  Future<void> addShift(ShiftModel shift) async {
    final batch = _firestore.batch();
    
    // 1. Add/Set the shift document
    batch.set(_firestore.collection(_shiftsCollection).doc(shift.id), shift.toFirestore());
    
    // 2. Update all assigned members to include this shiftId
    for (var userId in shift.assignedUserIds) {
      batch.update(_firestore.collection(_employeesCollection).doc(userId), {
        'assignedShiftIds': FieldValue.arrayUnion([shift.id]),
      });
    }
    
    return batch.commit();
  }

  Future<void> updateShift(ShiftModel shift) async {
    final batch = _firestore.batch();

    // 1. Update the shift document
    batch.set(_firestore.collection(_shiftsCollection).doc(shift.id), shift.toFirestore());

    // 2. Update current assigned members to include this shiftId
    for (var userId in shift.assignedUserIds) {
      batch.update(_firestore.collection(_employeesCollection).doc(userId), {
        'assignedShiftIds': FieldValue.arrayUnion([shift.id]),
      });
    }

    // Note: To be perfect, we should also remove shiftId for users who were REMOVED from the shift
    // but that would require fetching the OLD shift state first. 
    // For now, setting it for the new ones is the primary requirement.

    return batch.commit();
  }

  Future<void> deleteShift(String id) {
    return _firestore
        .collection(_shiftsCollection)
        .doc(id)
        .delete();
  }

  // ────────────── FCM Tokens ──────────────
  Future<void> saveAdminToken(String adminId, String token) {
    return _firestore.collection('admins').doc(adminId).update({
      'fcmToken': token,
    });
  }

  Future<void> saveEmployeeToken(String empId, String token) {
    return _firestore.collection(_employeesCollection).doc(empId).update({
      'fcmToken': token,
    });
  }

  Future<List<String>> getAdminTokens() async {
    final snap = await _firestore.collection('admins').get();
    return snap.docs
        .map((d) => (d.data())['fcmToken'] as String?)
        .where((t) => t != null && t.isNotEmpty)
        .cast<String>()
        .toList();
  }

  Future<String?> getEmployeeToken(String empId) async {
    final doc = await _firestore.collection(_employeesCollection).doc(empId).get();
    if (doc.exists) {
      return (doc.data() as Map<String, dynamic>?)?['fcmToken'];
    }
    return null;
  }

  // ────────────── Salary Config ──────────────
  static const String _salaryConfigCollection = 'salary_config';

  Future<SalaryConfigModel?> getSalaryConfig(String userId) async {
    final doc = await _firestore.collection(_salaryConfigCollection).doc(userId).get();
    if (doc.exists) {
      return SalaryConfigModel.fromFirestore(doc);
    }
    return null;
  }

  Stream<List<SalaryConfigModel>> getAllSalaryConfigs() {
    return _firestore
        .collection(_salaryConfigCollection)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => SalaryConfigModel.fromFirestore(doc)).toList());
  }

  Future<void> saveSalaryConfig(SalaryConfigModel config) {
    return _firestore
        .collection(_salaryConfigCollection)
        .doc(config.userId)
        .set(config.toFirestore());
  }

  Future<void> deleteSalaryConfig(String userId) {
    return _firestore
        .collection(_salaryConfigCollection)
        .doc(userId)
        .delete();
  }

  // ────────────── Leaves ──────────────
  Stream<List<LeaveRequestModel>> getAllLeaveRequests() {
    // Note: This requires a composite index in Firestore for collection group 'Leaves'
    return _firestore
        .collectionGroup('Leaves')
        .snapshots()
        .asyncMap((snapshot) async {
          List<LeaveRequestModel> leaves = [];
          for (var doc in snapshot.docs) {
            // Get employee info from parent document
            final empDoc = await doc.reference.parent.parent!.get();
            final empData = empDoc.data() as Map<String, dynamic>?;
            final empName = empData?['name'] ?? 'Unknown';
            leaves.add(LeaveRequestModel.fromFirestore(doc, empDoc.id, empName));
          }
          return leaves;
        });
  }

  Future<void> updateLeaveStatus(String employeeId, String leaveId, String status) {
    return _firestore
        .collection(_employeesCollection)
        .doc(employeeId)
        .collection('Leaves')
        .doc(leaveId)
        .update({'status': status});
  }

  // ────────────── Supabase Storage ──────────────
  Future<Map<String, String>> uploadEmployeePhoto(String userId, dynamic file, String fileName) async {
    final path = 'profiles/$userId/$fileName';
    
    // For web, 'file' might be Uint8List, for mobile File
    if (file is File) {
      await _supabase.storage.from(_bucketName).upload(path, file);
    } else {
      await _supabase.storage.from(_bucketName).uploadBinary(path, file);
    }

    final String publicUrl = _supabase.storage.from(_bucketName).getPublicUrl(path);
    return {'url': publicUrl, 'path': path};
  }

  Future<void> deleteEmployeePhoto(String path) async {
    try {
      await _supabase.storage.from(_bucketName).remove([path]);
    } catch (e) {
      print('Error deleting photo: $e');
    }
  }

  // ────────────── Per-User Locations (Employees/{uid}/locations) ──────────────
  Stream<List<LocationModel>> getUserLocations(String userId) {
    return _firestore
        .collection(_employeesCollection)
        .doc(userId)
        .collection('locations')
        .snapshots()
        .map((snap) => snap.docs.map((d) => LocationModel.fromFirestore(d)).toList());
  }

  Future<void> addUserLocation(String userId, LocationModel location) {
    return _firestore
        .collection(_employeesCollection)
        .doc(userId)
        .collection('locations')
        .doc(location.id)
        .set(location.toFirestore());
  }

  Future<void> updateUserLocation(String userId, LocationModel location) {
    return _firestore
        .collection(_employeesCollection)
        .doc(userId)
        .collection('locations')
        .doc(location.id)
        .update(location.toFirestore());
  }

  Future<void> deleteUserLocation(String userId, String locationId) {
    return _firestore
        .collection(_employeesCollection)
        .doc(userId)
        .collection('locations')
        .doc(locationId)
        .delete();
  }

  // ────────────── Chat ──────────────
  static const String _chatsCollection = 'chats';

  /// Returns all chat threads for the admin (ordered by last message time).
  Stream<List<ChatModel>> getChats() {
    return _firestore
        .collection(_chatsCollection)
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => ChatModel.fromFirestore(d)).toList());
  }

  /// Returns messages for a specific chatId, ordered oldest first.
  Stream<List<MessageModel>> getChatMessages(String chatId) {
    return _firestore
        .collection(_chatsCollection)
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map((d) => MessageModel.fromFirestore(d)).toList());
  }

  /// Sends a message and updates the parent chat's lastMessage.
  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String receiverId,
    required String message,
  }) async {
    final now = DateTime.now();
    final msgRef = _firestore
        .collection(_chatsCollection)
        .doc(chatId)
        .collection('messages')
        .doc();

    final msg = MessageModel(
      id: msgRef.id,
      senderId: senderId,
      receiverId: receiverId,
      message: message,
      timestamp: now,
      seen: false,
    );

    final batch = _firestore.batch();
    batch.set(msgRef, msg.toFirestore());
    batch.update(_firestore.collection(_chatsCollection).doc(chatId), {
      'lastMessage': message,
      'lastMessageTime': Timestamp.fromDate(now),
    });
    await batch.commit();
  }

  /// Mark all unseen messages in a chat as seen.
  Future<void> markMessagesAsSeen(String chatId, String currentUserId) async {
    final msgs = await _firestore
        .collection(_chatsCollection)
        .doc(chatId)
        .collection('messages')
        .where('receiverId', isEqualTo: currentUserId)
        .where('seen', isEqualTo: false)
        .get();

    final batch = _firestore.batch();
    for (final doc in msgs.docs) {
      batch.update(doc.reference, {'seen': true});
    }
    await batch.commit();
  }

  /// Creates a chat thread if it doesn't exist, returns the chatId.
  Future<String> createOrGetChat({
    required String adminId,
    required String employeeId,
    required String employeeName,
    String? employeePhotoUrl,
  }) async {
    // Use a deterministic chatId: adminId_employeeId
    final chatId = '${adminId}_$employeeId';
    final ref = _firestore.collection(_chatsCollection).doc(chatId);
    final doc = await ref.get();
    if (!doc.exists) {
      await ref.set({
        'adminId': adminId,
        'employeeId': employeeId,
        'employeeName': employeeName,
        'employeePhotoUrl': employeePhotoUrl,
        'lastMessage': '',
        'lastMessageTime': Timestamp.fromDate(DateTime.now()),
        'unreadCount': 0,
      });
    }
    return chatId;
  }
}

