import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/app_error.dart';
import '../../core/models.dart';

int clampClaimQuantity(int requested, int available) {
  if (available <= 0) return 0;
  final maxAllowed = available > 50 ? 50 : available;
  if (requested < 1) return 1;
  if (requested > maxAllowed) return maxAllowed;
  return requested;
}

class ClaimService {
  ClaimService(this.auth, this.db);
  final FirebaseAuth auth;
  final FirebaseFirestore db;

  Future<PickupCode> reserve(String bagId) async =>
      (await reserveMultiple(bagId, 1)).first;

  Future<PickupCode> claimDonation(String bagId) async =>
      (await claimDonations(bagId, 1)).first;

  Future<List<PickupCode>> reserveMultiple(String bagId, int quantity) =>
      _claimMany(bagId, 'paid', UserRole.customer, quantity);

  Future<List<PickupCode>> claimDonations(String bagId, int quantity) =>
      _claimMany(bagId, 'free', UserRole.charity, quantity);

  Future<List<PickupCode>> _claimMany(
    String bagId,
    String mode,
    UserRole requiredRole,
    int quantity,
  ) async {
    if (quantity < 1) {
      throw const AppError('Choose at least 1 bag.');
    }
    if (quantity > 50) {
      throw const AppError('You can claim at most 50 bags at once.');
    }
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
        .limit(quantity + 10)
        .get(const GetOptions(source: Source.server));
    if (candidates.docs.length < quantity) {
      if (candidates.docs.isEmpty) {
        throw const AppError(
          'All bags have been claimed. Refresh to see other offers.',
        );
      }
      final left = candidates.docs.length;
      throw AppError(
        'Only $left bag${left == 1 ? '' : 's'} left. Lower the quantity and try again.',
      );
    }

    final pool = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
      candidates.docs,
    );
    for (var attempt = 0; attempt < 3; attempt++) {
      if (pool.length < quantity) break;
      final selected = pool.take(quantity).toList();
      final tokens = List<String>.generate(quantity, (_) => _newToken());
      final unavailableIds = <String>{};
      try {
        await db.runTransaction((transaction) async {
          unavailableIds.clear();
          final currentBag = await transaction.get(
            db.collection('bags').doc(bagId),
          );
          final bagData = currentBag.data();
          if (bagData == null ||
              bagData['closed'] == true ||
              !(bagData['pickupEnd'] as Timestamp).toDate().isAfter(
                DateTime.now(),
              )) {
            throw const AppError('This offer is no longer available.');
          }
          final snaps = <DocumentSnapshot<Map<String, dynamic>>>[];
          for (final candidate in selected) {
            snaps.add(await transaction.get(candidate.reference));
          }
          for (final snap in snaps) {
            final current = snap.data();
            if (current?['status'] != 'available' || current?['mode'] != mode) {
              unavailableIds.add(snap.id);
            }
          }
          if (unavailableIds.isNotEmpty) {
            throw const _SlotsContended();
          }
          for (var i = 0; i < selected.length; i++) {
            transaction.update(selected[i].reference, {
              'status': 'reserved',
              'claimantUid': uid,
              'pickupToken': tokens[i],
              'claimedAt': FieldValue.serverTimestamp(),
            });
          }
        });
        return [
          for (var i = 0; i < selected.length; i++)
            PickupCode(bagId: bagId, slotId: selected[i].id, token: tokens[i]),
        ];
      } on _SlotsContended {
        pool.removeWhere((doc) => unavailableIds.contains(doc.id));
        continue;
      } on FirebaseException catch (error) {
        if (error.code == 'aborted') continue;
        rethrow;
      }
    }
    throw const AppError(
      'Not enough bags left. Refresh and choose a smaller quantity.',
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

class _SlotsContended implements Exception {
  const _SlotsContended();
}
