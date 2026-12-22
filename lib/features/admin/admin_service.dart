import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/app_error.dart';
import '../../core/models.dart';

class AdminService {
  AdminService(this.auth, this.db);

  final FirebaseAuth auth;
  final FirebaseFirestore db;

  Future<void> submitCharityDocument(CharityDocumentDraft draft) async {
    draft.validate();
    final uid = auth.currentUser?.uid;
    if (uid == null) {
      throw const AppError('Sign in again to upload your document.');
    }
    await db.collection('charityDocuments').doc(uid).set({
      'uid': uid,
      'documentTitle': draft.title.trim(),
      'mimeType': 'image/jpeg',
      'bytes': Blob(draft.documentBytes!),
      'submittedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> reviewCharity({
    required String charityUid,
    required bool approve,
    String note = '',
  }) async {
    if (auth.currentUser?.uid == null) {
      throw const AppError('Sign in as an admin to review charities.');
    }
    final trimmedNote = note.trim();
    if (trimmedNote.length > 300) {
      throw const AppError('Review note must be 300 characters or fewer.');
    }
    await db.collection('users').doc(charityUid).update({
      'charityApproved': approve,
      'charityReviewStatus': approve ? 'approved' : 'rejected',
      'charityReviewNote': trimmedNote,
    });
  }

  Future<void> setShopDisabled({
    required String shopId,
    required bool disabled,
  }) async {
    if (auth.currentUser?.uid == null) {
      throw const AppError('Sign in as an admin to manage shops.');
    }
    await db.collection('shops').doc(shopId).update({'disabled': disabled});
  }
}

