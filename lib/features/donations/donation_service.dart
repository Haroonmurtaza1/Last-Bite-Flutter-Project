import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/app_error.dart';

class DonationService {
  DonationService(this.auth, this.db);
  final FirebaseAuth auth;
  final FirebaseFirestore db;

  Future<void> convert(String bagId, int quantity) async {
    if (quantity < 1 || quantity > 50) {
      throw const AppError('Choose 1 to 50 available bags.');
    }
    final uid = auth.currentUser?.uid;
    if (uid == null) throw const AppError('Sign in as the shop owner.');
    final bagRef = db.collection('bags').doc(bagId);
    final bag = await bagRef.get(const GetOptions(source: Source.server));
    final bagData = bag.data();
    final pickupEnd = (bagData?['pickupEnd'] as Timestamp?)?.toDate();
    if (bagData?['shopId'] != uid ||
        bagData?['closed'] == true ||
        pickupEnd == null ||
        !pickupEnd.isAfter(DateTime.now())) {
      throw const AppError(
        'Only the owner can donate bags from an open offer.',
      );
    }
    final candidates = await db
        .collection('slots')
        .where('bagId', isEqualTo: bagId)
        .where('mode', isEqualTo: 'paid')
        .where('status', isEqualTo: 'available')
        .limit(quantity)
        .get(const GetOptions(source: Source.server));
    if (candidates.docs.length < quantity) {
      throw const AppError(
        'Fewer bags are available. Refresh the offer and try again.',
      );
    }
    await db.runTransaction((transaction) async {
      final currentBag = await transaction.get(bagRef);
      final currentData = currentBag.data();
      final currentEnd = (currentData?['pickupEnd'] as Timestamp?)?.toDate();
      if (currentData?['closed'] == true ||
          currentEnd == null ||
          !currentEnd.isAfter(DateTime.now())) {
        throw const AppError('This offer is closed or expired.');
      }
      final snapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final candidate in candidates.docs) {
        snapshots.add(await transaction.get(candidate.reference));
      }
      if (snapshots.any(
        (slot) =>
            slot.data()?['status'] != 'available' ||
            slot.data()?['mode'] != 'paid',
      )) {
        throw const AppError(
          'Availability changed. Refresh the offer and try again.',
        );
      }
      for (final candidate in candidates.docs) {
        transaction.update(candidate.reference, {'mode': 'free'});
      }
    });
  }
}
