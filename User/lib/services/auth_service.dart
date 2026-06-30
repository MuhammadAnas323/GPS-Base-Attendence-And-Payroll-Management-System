import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Stream of auth changes
  Stream<User?> get authStateChanges {
    try {
      return _auth.authStateChanges();
    } catch (e) {
      return const Stream.empty();
    }
  }

  // Register User
  Future<User?> registerUser({
    required String email,
    required String password,
    required String fullName,
    required String currentDeviceId,
  }) async {
    try {
      // 1. Device Binding Check (Before account creation)
      QuerySnapshot deviceCheck = await _firestore
          .collection('Employees')
          .where('deviceId', isEqualTo: currentDeviceId)
          .limit(1)
          .get();

      if (deviceCheck.docs.isNotEmpty) {
        throw 'This device already has a registered user.';
      }

      // 2. Create user in Firebase Auth
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? user = result.user;

      if (user != null) {
        // 3. Create user document in Firestore 'Employees' collection
        await _firestore.collection('Employees').doc(user.uid).set({
          'fullName': fullName,
          'email': email,
          'role': 'Employee',
          'deviceId': currentDeviceId,
          'assignedLocationId': null,
          'shiftStart': '09:00',
          'shiftEnd': '17:00',
          'createdAt': FieldValue.serverTimestamp(),
        });
        return user;
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw e.message ?? 'An unknown error occurred';
    } catch (e) {
      throw 'An error occurred during registration: $e';
    }
  }

  // Login User
  Future<User?> loginUser({
    required String email,
    required String password,
    required String currentDeviceId,
  }) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? user = result.user;

      if (user != null) {
        // Fetch user data from Firestore
        DocumentSnapshot userDoc = await _firestore.collection('Employees').doc(user.uid).get();
        if (!userDoc.exists) {
          await _auth.signOut();
          throw 'User record not found in database';
        }

        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        
        // Role Validation
        String role = userData['role']?.toString().toLowerCase() ?? '';
        if (role != 'employee' && role != 'admin') {
          await _auth.signOut();
          throw 'Access denied. Account role not recognized.';
        }

        // Device Binding
        String? boundDeviceId = userData['deviceId'];
        if (boundDeviceId == null) {
          // First time login or binding reset, bind this device
          await _firestore.collection('Employees').doc(user.uid).update({
            'deviceId': currentDeviceId,
          });
        } else if (boundDeviceId != currentDeviceId) {
          await _auth.signOut();
          throw 'This account is bound to another device. Please contact admin.';
        }

        return user;
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw e.message ?? 'An unknown error occurred';
    } catch (e) {
      rethrow;
    }
  }

  // Sign User Out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Reset Password
  Future<void> resetPassword({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw e.message ?? 'An unknown error occurred';
    } catch (e) {
      throw 'An error occurred while sending password reset email: $e';
    }
  }
}
