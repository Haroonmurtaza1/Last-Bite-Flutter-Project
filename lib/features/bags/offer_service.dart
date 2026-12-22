import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/app_error.dart';
import '../../core/models.dart';

class OfferService {
  OfferService(this.auth, this.db);
  final FirebaseAuth auth;
  final FirebaseFirestore db;

  Future<String> create(OfferDraft draft) async {
    draft.validate();
    final uid = auth.currentUser?.uid;
    if (uid == null) throw const AppError('Sign in as a shop to post bags.');
    final shop = await db.collection('shops').doc(uid).get();
    if (!shop.exists) throw const AppError('Complete your shop profile first.');
    if (shop.data()?['disabled'] == true) {
      throw const AppError('Your shop is currently disabled by an admin.');
    }

    final bag = db.collection('bags').doc();
    final batch = db.batch();
    final image = db.collection('bagImages').doc(bag.id);
    batch.set(bag, {
      'shopId': uid,
      'category': draft.category.trim(),
      'details': draft.details.trim(),
      'originalPricePkr': draft.originalPricePkr,
      'pricePkr': draft.pricePkr,
      'quantity': draft.quantity,
      'pickupStart': Timestamp.fromDate(draft.pickupStart),
      'pickupEnd': Timestamp.fromDate(draft.pickupEnd),
      'closed': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(image, {
      'bagId': bag.id,
      'shopId': uid,
      'mimeType': 'image/jpeg',
      'bytes': Blob(draft.photoBytes!),
      'createdAt': FieldValue.serverTimestamp(),
    });
    for (var i = 0; i < draft.quantity; i++) {
      batch.set(db.collection('slots').doc(), {
        'bagId': bag.id,
        'shopId': uid,
        'mode': 'paid',
        'status': 'available',
        'claimantUid': null,
        'pickupToken': null,
        'claimedAt': null,
        'collectedAt': null,
      });
    }
    await batch.commit();
    return bag.id;
  }

  Future<void> close(String bagId) async {
    final bag = db.collection('bags').doc(bagId);
    final snapshot = await bag.get(const GetOptions(source: Source.server));
    if (snapshot.data()?['shopId'] != auth.currentUser?.uid) {
      throw const AppError('Only this shop can close the offer.');
    }
    if (snapshot.data()?['closed'] == true) return;
    await bag.update({'closed': true});
  }
}
