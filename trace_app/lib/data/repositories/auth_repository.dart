import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ─── Current User ─────────────────────────────────────────────────
  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ─── Register ─────────────────────────────────────────────────────
  Future<UserModel> register({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String role,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await cred.user?.updateDisplayName(name);

    final user = UserModel(
      userId: cred.user!.uid,
      email: email,
      phone: phone,
      name: name,
      role: role,
      createdAt: DateTime.now(),
      devices: const [],
    );

    await _firestore.collection('users').doc(user.userId).set({
      'uid': user.userId,
      'fullName': name,
      'email': email,
      'phone': phone,
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return user;
  }

  // ─── Login ────────────────────────────────────────────────────────
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final uid = cred.user!.uid;
    final snap = await _firestore.collection('users').doc(uid).get();
    if (snap.exists && snap.data() != null) {
      return UserModel.fromJson(uid, snap.data()!);
    }
    // Fallback if user record not in DB
    return UserModel(
      userId: uid,
      email: email,
      phone: '',
      name: cred.user?.displayName ?? 'User',
      role: 'fisherman',
      createdAt: DateTime.now(),
      devices: const [],
    );
  }

  // ─── Logout ───────────────────────────────────────────────────────
  Future<void> logout() async {
    await _auth.signOut();
  }

  // ─── Get User Profile ─────────────────────────────────────────────
  Future<UserModel?> getUserProfile(String uid) async {
    final snap = await _firestore.collection('users').doc(uid).get();
    if (!snap.exists || snap.data() == null) return null;
    return UserModel.fromJson(uid, snap.data()!);
  }

  // ─── Update FCM Token ─────────────────────────────────────────────
  Future<void> updateFcmToken(String uid, String token) async {
    await _firestore.collection('users').doc(uid).update({'fcmToken': token});
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});
