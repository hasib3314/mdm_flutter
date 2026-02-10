import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserModel?> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    if (credential.user == null) return null;
    return getUserModel(credential.user!.uid);
  }

  Future<UserModel?> registerUser({
    required String email,
    required String password,
    required String name,
    required String role,
    String deviceId = '',
  }) async {
    // Save current admin credentials to re-login after creating new user
    final currentUser = _auth.currentUser;
    final adminEmail = currentUser?.email;

    // Create a secondary FirebaseApp to avoid signing out the admin
    // Instead, we use a workaround: create user, save doc, then re-sign admin
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    if (credential.user == null) return null;

    final newUid = credential.user!.uid;

    final user = UserModel(
      uid: newUid,
      email: email,
      name: name,
      role: role,
      deviceId: deviceId,
    );

    await _firestore
        .collection('users')
        .doc(newUid)
        .set(user.toFirestore());

    // Re-sign in as admin if we were signed in before
    // Note: Admin needs to pass their password for re-auth
    // The caller should handle re-authentication if needed
    if (adminEmail != null && adminEmail != email) {
      await _auth.signOut();
    }

    return user;
  }

  /// Register a new user while keeping the admin signed in.
  /// Requires the admin's password to re-authenticate after user creation.
  Future<UserModel?> registerUserAsAdmin({
    required String email,
    required String password,
    required String name,
    required String role,
    required String adminEmail,
    required String adminPassword,
    String deviceId = '',
  }) async {
    // Create the new user (this will sign in as new user)
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    if (credential.user == null) return null;

    final user = UserModel(
      uid: credential.user!.uid,
      email: email,
      name: name,
      role: role,
      deviceId: deviceId,
    );

    await _firestore
        .collection('users')
        .doc(credential.user!.uid)
        .set(user.toFirestore());

    // Sign back in as admin
    await _auth.signInWithEmailAndPassword(
      email: adminEmail,
      password: adminPassword,
    );

    return user;
  }

  Future<UserModel?> getUserModel(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> updateFcmToken(String uid, String token) async {
    await _firestore.collection('users').doc(uid).update({
      'fcmToken': token,
    });
  }
}
