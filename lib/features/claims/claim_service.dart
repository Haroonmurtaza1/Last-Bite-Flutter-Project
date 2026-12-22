import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/app_error.dart';
import '../../core/models.dart';

class ClaimService {
  ClaimService(this.auth, this.db);
  final FirebaseAuth auth;
  final FirebaseFirestore db;

  Future<PickupCode> reserve(String bagId) =>
      _claim(bagId, 'paid', UserRole.customer);
  Future<PickupCode> claimDonation(String bagId) =>
      _claim(bagId, 'free', UserRole.charity);

  Future<PickupCode> _claim(
    String bagId,
    String mode,
    UserRole requiredRole,
  ) async {
    final uid = auth.currentUser?.uid;
    if (uid == null) throw const AppError('Sign in to claim a bag.');
    final user = await db
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server));
    final profile = AppProfile.fromDocument(user);
    if (profile.role != requiredRole ||
        (requiredRole == UserRole.charity && !profile.charityApproved)) {
      throw const AppError('This account cannot claim this bag.');
    }
    final bag = await db
        .collection('bags')
        .doc(bagId)
        .get(const GetOptions(source: Source.server));
    final data = bag.data();
    if (data == null ||
        data['closed'] == true ||
        !(data['pickupEnd'] as Timestamp).toDate().isAfter(DateTime.now())) {
      throw const AppError('This offer is no longer available.');
    }
    final candidates = await db
        .collection('slots')
        .where('bagId', isEqualTo: bagId)
        .where('mode', isEqualTo: mode)
        .where('status', isEqualTo: 'available')
        .limit(10)
        .get(const GetOptions(source: Source.server));
    if (candidates.docs.isEmpty) {
      throw const AppError(
        'All bags have been claimed. Refresh to see other offers.',
      );
    }

    for (final candidate in candidates.docs) {
      final token = _newToken();
      try {
        await db.runTransaction((transaction) async {
          final currentBag = await transaction.get(
            db.collection('bags').doc(bagId),
          );
          final slot = await transaction.get(candidate.reference);
          final current = slot.data();
          if (currentBag.data()?['closed'] == true ||
              !(currentBag.data()?['pickupEnd'] as Timestamp).toDate().isAfter(
                DateTime.now(),
              ) ||
              current?['status'] != 'available' ||
              current?['mode'] != mode) {
            throw const AppError('This bag was just claimed.');
          }
          transaction.update(candidate.reference, {
            'status': 'reserved',
            'claimantUid': uid,
            'pickupToken': token,
            'claimedAt': FieldValue.serverTimestamp(),
          });
        });
        return PickupCode(bagId: bagId, slotId: candidate.id, token: token);
      } on AppError {
        continue;
      } on FirebaseException catch (error) {
        if (error.code == 'aborted') continue;
        rethrow;
      }
    }
    throw const AppError(
      'The remaining bags were just claimed. Refresh and try again.',
    );
  }

  String _newToken() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}
