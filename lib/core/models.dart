import 'package:cloud_firestore/cloud_firestore.dart';

import 'dart:typed_data';

String normalizeCity(String value) =>
    value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

bool sameCity(String customerCity, String shopCity) =>
    normalizeCity(customerCity).isNotEmpty &&
    normalizeCity(customerCity) == normalizeCity(shopCity);

String? validateDisplayName(String value) {
  final trimmed = value.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (trimmed.length < 2 ||
      trimmed.length > 60 ||
      !RegExp(r'[A-Za-z]').hasMatch(trimmed) ||
      !RegExp(r"^[A-Za-z0-9\s.'-]+$").hasMatch(trimmed)) {
    return 'Enter a valid name using letters (at least 2 characters).';
  }
  return null;
}

String? validateCityName(String value) {
  final trimmed = value.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (trimmed.length < 2 ||
      trimmed.length > 50 ||
      !RegExp(r"^[A-Za-z][A-Za-z\s'-]*$").hasMatch(trimmed)) {
    return 'Enter a valid city name using letters.';
  }
  return null;
}

String? validateEmailAddress(String value) {
  final trimmed = value.trim();
  if (trimmed.contains('..') ||
      !RegExp(
        r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
      ).hasMatch(trimmed)) {
    return 'Enter a valid email address (e.g. name@example.com).';
  }
  return null;
}

String? validateNewPassword(String value) {
  if (value.trim().length < 8 ||
      value.length > 72 ||
      !RegExp(r'[A-Za-z]').hasMatch(value) ||
      !RegExp(r'[0-9]').hasMatch(value)) {
    return 'Password must be at least 8 characters with a letter and a number.';
  }
  return null;
}

enum UserRole { customer, shop, charity, admin }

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
    this.charityReviewStatus = 'pending',
    this.charityReviewNote = '',
  });

  final String uid;
  final String displayName;
  final UserRole role;
  final bool charityApproved;
  final String city;
  final String charityReviewStatus;
  final String charityReviewNote;

  factory AppProfile.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final approved = data['charityApproved'] as bool? ?? false;
    final rawStatus = data['charityReviewStatus'];
    final status = rawStatus is String && rawStatus.trim().isNotEmpty
        ? rawStatus.trim()
        : (approved ? 'approved' : 'pending');
    return AppProfile(
      uid: doc.id,
      displayName: data['displayName'] as String? ?? '',
      role: UserRole.values.byName(data['role'] as String? ?? 'customer'),
      charityApproved: approved,
      city: data['city'] as String? ?? '',
      charityReviewStatus: status,
      charityReviewNote: data['charityReviewNote'] as String? ?? '',
    );
  }
}

class CharityDocumentDraft {
  const CharityDocumentDraft({
    required this.title,
    this.documentBytes,
  });

  final String title;
  final Uint8List? documentBytes;

  void validate() {
    final trimmed = title.trim();
    if (trimmed.isEmpty || trimmed.length > 120) {
      throw ArgumentError('Enter a document title (1 to 120 characters).');
    }
    if (documentBytes == null ||
        documentBytes!.isEmpty ||
        documentBytes!.length > 160 * 1024) {
      throw ArgumentError('Attach a verification document under 160 KB.');
    }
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
    this.details = '',
    this.photoBytes,
  });

  final String category;
  final int originalPricePkr;
  final int pricePkr;
  final int quantity;
  final DateTime pickupStart;
  final DateTime pickupEnd;
  final String details;
  final Uint8List? photoBytes;

  void validate() {
    if (photoBytes == null ||
        photoBytes!.isEmpty ||
        photoBytes!.length > 160 * 1024) {
      throw ArgumentError('Add a bag photo under 160 KB.');
    }
    final trimmedCategory = category.trim();
    if (trimmedCategory.isEmpty || trimmedCategory.length > 40) {
      throw ArgumentError('Enter a food category (1 to 40 characters).');
    }
    if (details.trim().length > 300) {
      throw ArgumentError('Bag details must be 300 characters or fewer.');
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
