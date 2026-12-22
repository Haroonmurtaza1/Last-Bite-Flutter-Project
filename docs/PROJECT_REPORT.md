# LastBite project report

## Project overview

LastBite is an Android-first Flutter course app for reducing end-of-day food waste. Shops offer discounted food bags, customers reserve them for collection, and approved charities claim bags that shops convert to free donations. Cash payment happens at the counter. A QR code links a successful claim to a one-time pickup confirmation.

The app uses Flutter and Riverpod for the interface and services, Firebase Authentication for accounts, and Cloud Firestore for live records and offline read caching. It is designed to operate on the Firebase Spark plan. The project currently targets Android and is configured for Firebase project `lastbite-3d900`.

## Features implemented

| Area | Current behavior |
| --- | --- |
| Customer | Select a city, browse its offers in a photo-led list, filter, save favourites, reserve, view QR and pickup history, open directions |
| Shop | Save profile and draggable map pin, add a required camera/gallery bag photo, post stock, view counts, convert available bags to donations, scan QR, see dashboard |
| Charity | Wait for manual approval, claim free bags, view QR and pickup history |
| Data protection | Role and ownership rules, transactional claims and pickups, one slot per bag, one-time token confirmation |
| Demo | Repeatable local emulator seed with five accounts, two cities, two illustrated photo offers and future pickup windows |

The two bundled demo photos are AI-generated illustrations. They do not show real shops or guarantee the exact contents of a bag.

## Design and architecture decisions

The customer screen is list-only so its image, price, pickup window, and stock are visible together. City matching uses customer and shop profile text after case and whitespace normalization. A city selection remains available when GPS is denied. The shop drags an OpenStreetMap pin inside the app; Google Maps opens externally for location viewing and directions. This avoids a billing-enabled embedded Google Maps SDK.

Bag images are resized and compressed to at most 160 KiB, then stored in `bagImages/{bagId}` rather than in the offer document. New offers require a photo. Existing offers without one show a category fallback. A Firestore batch creates the offer, photo, and stock slots together. This is suitable for a small course demo, but a larger production product should use a dedicated image service. Firestore has a 1 MiB document limit, and Firebase Cloud Storage requires Blaze.

The visual system uses market green, chalk, and wheat, with photos leading offer cards, a clear price and pickup band, plain buttons, and short entry motion. Copy such as “Good food deserves a second chance” supports the concept without making unsupported impact claims. The design-taste-frontend skill informed hierarchy, consistency, and motion; its website checker is not applicable to native Flutter screens.

## Verification completed on this machine

- `flutter pub get`: dependency resolution completed after aligning `latlong2` with the draggable-marker package.
- Flutter analyzer: **No issues found**.
- Flutter unit tests: **10 passed**.
- `npm.cmd run test:rules`: **13 passed** on the Firestore emulator.
- Local Auth and Firestore seed: **5 accounts and 2 photo offers created** in the emulators.
- Debug Android APK: **built successfully** at `build/app/outputs/flutter-apk/app-debug.apk`.

The Flutter CLI wrapper initially stalled in this environment, so the successful Flutter analyzer, tests, and build were run through the installed Flutter tool snapshot. The machine reported no connected Android device and no configured Android virtual device. The current APK was therefore not launched or visually inspected here.

## Files changed and remaining work

Changed application files: `lib/main.dart`, `lib/core/models.dart`, `lib/core/theme.dart`, `lib/core/bag_image.dart`, `lib/core/map_links.dart`, `lib/features/auth/auth_service.dart`, `lib/features/bags/offer_service.dart`, `lib/features/customer/customer_home.dart`, `lib/features/shops/shop_home.dart`, `lib/features/shops/shop_service.dart`, and `lib/features/shops/shop_pin_picker.dart`. Configuration and checks: `pubspec.yaml`, `pubspec.lock`, `package.json`, `firebase.json`, `firestore.rules`, `android/app/src/debug/AndroidManifest.xml`, `test/core_models_test.dart`, and `test/firestore_rules.test.mjs`. Demo assets and seed: `scripts/seed_demo.mjs` and `assets/demo/bakery.jpg`, `assets/demo/meals.jpg`. Guidance: `README.md`, `docs/PRODUCT.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN.md`, `docs/TASKS.md`, `docs/TESTING.md`, the four initial handoff documents, and the new two-member split and viva guides in this folder.

The next task is the full Android three-role demonstration and visual inspection at 360 dp, large text, dark mode, reduced motion, denied location permission, and slow or offline connectivity. Camera/gallery photo picking, pin dragging, and Google Maps handoff must be checked on a device. Updated Firestore rules must be deployed by the project owner before using the new fields and photo flow against the live Firebase project. The app is not claimed complete until the three-role demo passes.

The two-member ownership and presentation split is in `docs/TEAM_WORK_SPLIT.md`. Individual preparation guides are `docs/VIVA_SUBHAN.md` and `docs/VIVA_HAROON.md`. These are forward-looking assignments, not a record of past code authorship.

### Two-member handoff update

Changed files: `docs/TEAM_WORK_SPLIT.md`, `docs/VIVA_SUBHAN.md`, `docs/VIVA_HAROON.md`, `README.md`, and this report. Check: verified that all three new documents exist and reference the correct member and demo responsibilities. No app code changed, so the earlier analyzer and test results above remain the most recent code checks. Unresolved: device-only three-role and accessibility verification, plus live rules deployment by the project owner. Next task: Subhan and Haroon run their assigned checks together and record the outcomes here.

## References

- Local source of truth: `docs/PRODUCT.md`, `docs/ARCHITECTURE.md`, `docs/TESTING.md`, and `docs/TASKS.md`.
- Firebase limits: https://firebase.google.com/docs/firestore/quotas
- Firebase Storage billing requirement: https://firebase.google.com/docs/storage/faqs-storage-changes-announced-sept-2024
- Google Maps URLs: https://developers.google.com/maps/documentation/urls/get-started
