import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/employee_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<EmployeeModel?> signInWithEmailAndPassword(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(email: email, password: password);
      User? user = result.user;

      if (user != null) {
        // Check if user exists in the 'admins' or 'admin' collection
        DocumentSnapshot doc = await _firestore.collection('admins').doc(user.uid).get();
        if (!doc.exists) {
          doc = await _firestore.collection('admin').doc(user.uid).get();
        }

        if (doc.exists) {
          return EmployeeModel.fromFirestore(doc);
        } else {
          // Not an admin — deny access
          await _auth.signOut();
          throw FirebaseAuthException(
            code: 'unauthorized',
            message: 'Access denied. Only admins can access this dashboard.',
          );
        }
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  Future<EmployeeModel?> registerWithEmailAndPassword(String email, String password, String name) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      User? user = result.user;

      if (user != null) {
        EmployeeModel newAdmin = EmployeeModel(
          id: user.uid,
          name: name,
          email: email,
          role: 'admin',
          isActive: true,
          department: 'Management',
          designation: 'Administrator',
          assignedShiftIds: ['general'],
          joinedAt: DateTime.now(),
          assignedLocationIds: [],
        );

        // Store admin data in the dedicated 'admins' collection
        await _firestore.collection('admins').doc(user.uid).set(newAdmin.toFirestore());
        return newAdmin;
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  Future<EmployeeModel?> registerAdminWithoutLogout(String email, String password, String name, String role) async {
    try {
      FirebaseApp secondaryApp;
      try {
        secondaryApp = Firebase.app('SecondaryApp');
      } catch (e) {
        secondaryApp = await Firebase.initializeApp(
          name: 'SecondaryApp',
          options: Firebase.app().options,
        );
      }

      UserCredential result = await FirebaseAuth.instanceFor(app: secondaryApp)
          .createUserWithEmailAndPassword(email: email, password: password);
      User? user = result.user;

      if (user != null) {
        EmployeeModel newAdmin = EmployeeModel(
          id: user.uid,
          name: name,
          email: email,
          role: role.toLowerCase(),
          isActive: true,
          department: 'Management',
          designation: role,
          assignedShiftIds: ['general'],
          joinedAt: DateTime.now(),
          assignedLocationIds: [],
        );

        // Store admin data in the primary firestore
        await _firestore.collection('admins').doc(user.uid).set(newAdmin.toFirestore());
        
        // Clean up secondary app
        await secondaryApp.delete();
        
        return newAdmin;
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<EmployeeModel?> getCurrentAdmin() async {
    User? user = _auth.currentUser;
    if (user != null) {
      // Resolve session from the dedicated 'admins' or 'admin' collection
      DocumentSnapshot doc = await _firestore.collection('admins').doc(user.uid).get();
      if (!doc.exists) {
        doc = await _firestore.collection('admin').doc(user.uid).get();
      }
      if (doc.exists) {
        return EmployeeModel.fromFirestore(doc);
      }
    }
    return null;
  }
}
