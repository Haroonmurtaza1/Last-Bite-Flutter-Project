import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/app_error.dart';
import '../../core/models.dart';

class ShopService {
  ShopService(this.auth, this.db);
  final FirebaseAuth auth;
  final FirebaseFirestore db;

  Future<void> saveProfile({
    required String name,
    required String address,
    required String openingHours,
    required String city,
    required double lat,
    required double lng,
  }) async {
    final uid = auth.currentUser?.uid;
    if (uid == null) {
      throw const AppError('Sign in as a shop to save the profile.');
    }
    if (name.trim().isEmpty ||
        normalizeCity(city).isEmpty ||
        !lat.isFinite ||
        !lng.isFinite ||
        lat < -90 ||
        lat > 90 ||
        lng < -180 ||
        lng > 180) {
      throw const AppError('Enter a shop name and valid map location.');
    }
    final ref = db.collection('shops').doc(uid);
    final existing = await ref.get();
    final values = {
      'ownerUid': uid,
      'name': name.trim(),
      'address': address.trim(),
      'openingHours': openingHours.trim(),
      'city': city.trim().replaceAll(RegExp(r'\s+'), ' '),
      'lat': lat,
      'lng': lng,
    };
    if (existing.exists) {
      await ref.update(values);
    } else {
      await ref.set({...values, 'createdAt': FieldValue.serverTimestamp()});
    }
  }
}
