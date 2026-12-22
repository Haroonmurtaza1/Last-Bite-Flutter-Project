import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/admin/admin_service.dart';
import '../features/auth/auth_service.dart';
import '../features/bags/offer_service.dart';
import '../features/claims/claim_service.dart';
import '../features/donations/donation_service.dart';
import '../features/pickups/pickup_service.dart';
import '../features/reminders/reminder_service.dart';
import '../features/shops/shop_service.dart';

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(FirebaseAuth.instance, FirebaseFirestore.instance),
);
final shopServiceProvider = Provider<ShopService>(
  (ref) => ShopService(FirebaseAuth.instance, FirebaseFirestore.instance),
);
final offerServiceProvider = Provider<OfferService>(
  (ref) => OfferService(FirebaseAuth.instance, FirebaseFirestore.instance),
);
final claimServiceProvider = Provider<ClaimService>(
  (ref) => ClaimService(FirebaseAuth.instance, FirebaseFirestore.instance),
);
final donationServiceProvider = Provider<DonationService>(
  (ref) => DonationService(FirebaseAuth.instance, FirebaseFirestore.instance),
);
final pickupServiceProvider = Provider<PickupService>(
  (ref) => PickupService(FirebaseAuth.instance, FirebaseFirestore.instance),
);
final reminderServiceProvider = Provider<ReminderService>(
  (ref) => ReminderService(),
);
final adminServiceProvider = Provider<AdminService>(
  (ref) => AdminService(FirebaseAuth.instance, FirebaseFirestore.instance),
);
