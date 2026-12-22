import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/app_error.dart';
import '../../core/models.dart';

class PickupService {
  PickupService(this.auth, this.db);
  final FirebaseAuth auth;
  final FirebaseFirestore db;

  Future<void> confirm(String rawCode) async {
    final code = PickupCode.parse(rawCode);
    final uid = auth.currentUser?.uid;
    if (uid == null) throw const AppError('Sign in as the shop owner.');
    final slotRef = db.collection('slots').doc(code.slotId);
    await db.runTransaction((transaction) async {
      final slot = await transaction.get(slotRef);
      final data = slot.data();
      if (data == null ||
          data['bagId'] != code.bagId ||
          data['shopId'] != uid) {
        throw const AppError('This pickup code is not for your shop.');
      }
      if (data['status'] != 'reserved' || data['pickupToken'] != code.token) {
        throw const AppError('This code is invalid or has already been used.');
      }
      transaction.update(slotRef, {
        'status': 'collected',
        'collectedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
