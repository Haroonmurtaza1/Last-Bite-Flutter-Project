import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/app_error.dart';
import '../../core/models.dart';

class AuthService {
  AuthService(this.auth, this.db);

  final FirebaseAuth auth;
  final FirebaseFirestore db;

  Stream<User?> get authChanges => auth.authStateChanges();

  Stream<AppProfile?> watchProfile(String uid) => db
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((doc) => doc.exists ? AppProfile.fromDocument(doc) : null);

  Future<AppProfile?> currentProfile() async {
    final uid = auth.currentUser?.uid;
    if (uid == null) return null;
    final doc = await db.collection('users').doc(uid).get();
    return doc.exists ? AppProfile.fromDocument(doc) : null;
  }

  Future<void> register({
    required String email,
    required String password,
    required String displayName,
    required UserRole role,
    String city = '',
  }) async {
    final nameError = validateDisplayName(displayName);
    if (nameError != null) throw AppError(nameError);
    final emailError = validateEmailAddress(email);
    if (emailError != null) throw AppError(emailError);
    final passwordError = validateNewPassword(password);
    if (passwordError != null) throw AppError(passwordError);
    final name = displayName.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (role == UserRole.customer) {
      final cityError = validateCityName(city);
      if (cityError != null) throw AppError(cityError);
    }
    final credential = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = credential.user!.uid;
    try {
      await db.collection('users').doc(uid).set({
        'uid': uid,
        'displayName': name,
        'role': role.value,
        'charityApproved': false,
        'favouriteShopIds': <String>[],
        'city': city.trim().replaceAll(RegExp(r'\s+'), ' '),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      try {
        await credential.user?.delete();
      } catch (_) {
        await auth.signOut();
      }
      rethrow;
    }
  }

  Future<void> signIn(String email, String password) => auth
      .signInWithEmailAndPassword(email: email.trim(), password: password)
      .then((_) {});

  Future<void> signOut() => auth.signOut();

  Future<void> updateProfile(String displayName, String city) async {
    final nameError = validateDisplayName(displayName);
    if (nameError != null) throw AppError(nameError);
    final name = displayName.trim().replaceAll(RegExp(r'\s+'), ' ');
    final uid = auth.currentUser?.uid;
    if (uid == null) {
      throw const AppError('Sign in again to update your profile.');
    }
    final profile = await currentProfile();
    final cleanedCity = city.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (profile?.role == UserRole.customer || cleanedCity.isNotEmpty) {
      final cityError = validateCityName(cleanedCity);
      if (cityError != null) throw AppError(cityError);
    }
    await db.collection('users').doc(uid).update({
      'displayName': name,
      'city': cleanedCity,
    });
  }
}
