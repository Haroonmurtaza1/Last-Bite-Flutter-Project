import 'package:cloud_firestore/cloud_firestore.dart';

import 'dart:typed_data';

String normalizeCity(String value) =>
    value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

bool sameCity(String customerCity, String shopCity) =>
    normalizeCity(customerCity).isNotEmpty &&
    normalizeCity(customerCity) == normalizeCity(shopCity);

enum UserRole { customer, shop, charity }

extension UserRoleValue on UserRole {
  String get value => name;
}

class AppProfile {
  const AppProfile({
    required this.uid,
    required this.displayName,
    required this.role,
    required this.charityApproved,
    required this.city,
  });

  final String uid;
  final String displayName;
  final UserRole role;
  final bool charityApproved;
  final String city;

  factory AppProfile.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return AppProfile(
      uid: doc.id,
      displayName: data['displayName'] as String? ?? '',
      role: UserRole.values.byName(data['role'] as String? ?? 'customer'),
      charityApproved: data['charityApproved'] as bool? ?? false,
      city: data['city'] as String? ?? '',
    );
  }
}

class OfferDraft {
  const OfferDraft({
    required this.category,
    required this.originalPricePkr,
    required this.pricePkr,
    required this.quantity,
    required this.pickupStart,
    required this.pickupEnd,
    this.photoBytes,
  });

  final String category;
  final int originalPricePkr;
  final int pricePkr;
  final int quantity;
  final DateTime pickupStart;
  final DateTime pickupEnd;
  final Uint8List? photoBytes;

  void validate() {
    if (photoBytes == null ||
        photoBytes!.isEmpty ||
        photoBytes!.length > 160 * 1024) {
      throw ArgumentError('Add a bag photo under 160 KB.');
    }
    if (!{'bakery', 'meals', 'sweets'}.contains(category)) {
      throw ArgumentError('Choose bakery, meals, or sweets.');
    }
    if (quantity < 1 || quantity > 50) {
      throw ArgumentError('Enter a quantity from 1 to 50.');
    }
    if (pricePkr < 0 || originalPricePkr < pricePkr) {
      throw ArgumentError('Enter a valid price and original value.');
    }
    if (!pickupEnd.isAfter(pickupStart) || !pickupEnd.isAfter(DateTime.now())) {
      throw ArgumentError('Choose a pickup window that ends in the future.');
    }
  }
}

class PickupCode {
  const PickupCode({
    required this.bagId,
    required this.slotId,
    required this.token,
  });

  final String bagId;
  final String slotId;
  final String token;

  String encode() => 'lastbite:$bagId:$slotId:$token';

  static PickupCode parse(String raw) {
    final parts = raw.split(':');
    if (parts.length != 4 ||
        parts[0] != 'lastbite' ||
        parts.skip(1).any((part) => part.isEmpty)) {
      throw const FormatException('This is not a LastBite pickup code.');
    }
    return PickupCode(bagId: parts[1], slotId: parts[2], token: parts[3]);
  }
}
