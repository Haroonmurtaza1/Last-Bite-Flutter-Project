# LastBite work split: Subhan and Haroon

This is an ownership and presentation plan from this point forward. It assigns who will maintain, test, and explain each part; it does not claim who originally wrote the existing code.

| Member | Owns and explains | Main code and documents | Remaining checks to lead |
| --- | --- | --- | --- |
| **Subhan** | Customer and charity UX, auth/profile screens, city-only offer list, dynamic category filters, bag details, favourites, multi-bag quantity selector & QR cards, live GPS map + OSRM directions, local reminders, SocialBrief theme, launcher icon & accessibility | `lib/main.dart`, `lib/core/theme.dart`, `lib/core/models.dart`, `lib/core/bag_image.dart`, `lib/core/map_links.dart`, `lib/core/route_service.dart`, `lib/features/customer/live_directions_map.dart`, `lib/features/customer/customer_home.dart`, `lib/features/admin/charity_verification_view.dart`, `lib/features/reminders/reminder_service.dart`, `docs/DESIGN.md` | Test Lahore vs Karachi isolation; denied GPS & live blue dot + OSRM route fallback; multi-bag quantity clamping; charity doc upload; 360 dp, large text, light/dark, reduced motion |
| **Haroon** | Shop workflow, photo posting with free-text category & bag details, draggable shop pin, transactional services, Admin Portal (charity document review & shop enable/disable `Switch`), Firebase Spark rules, emulator tests & deployment handoff | `lib/core/providers.dart`, `lib/core/app_error.dart`, `lib/features/auth/auth_service.dart`, `lib/features/shops/`, `lib/features/bags/offer_service.dart`, `lib/features/claims/claim_service.dart`, `lib/features/donations/`, `lib/features/pickups/`, `lib/features/admin/admin_service.dart`, `lib/features/admin/admin_home.dart`, `firestore.rules`, `test/firestore_rules.test.mjs`, `scripts/seed_demo.mjs` | Test camera/gallery compression, custom category & bag details, donation conversion, QR scan & duplicate rejection, Admin approve/reject & shop toggle, run emulator rules tests |

## Shared handoff

1. Haroon verifies `firestore.rules` and `firestore.indexes.json` are deployed on `lastbite-3d900` (or runs local emulators and `scripts/seed_demo.mjs`). He confirms a shop can post a bag with photo, free-text category, and details.
2. Subhan signs in as customer and checks city isolation, dynamic filter chips, bag details box, live map + OSRM route preview, multi-bag quantity selector (`1..available`), QR cards, and directions.
3. Together, run the full four-role script in `docs/TESTING.md` and `docs/DEMO_WALKTHROUGH.md`: charity uploads a JPEG verification document, admin reviews & approves it (and tests the shop enable/disable `Switch`), charity claims donations, shop scans QRs and verifies duplicate rejection.
4. Both run `flutter analyze` and `flutter test` after changes (plus `npm.cmd run test:rules` when Firebase emulators are running). Word viva guides (`LastBite_Viva_Preparation_Subhan.docx` and `LastBite_Viva_Preparation_Haroon.docx`) stay local and ignored in `.gitignore`.

## Presentation order

- **Subhan, first half:** problem & four roles; SocialBrief UI & custom launcher icon; customer city selection, dynamic filters & bag details; live GPS map + OSRM route preview & Google Maps fallback; multi-bag quantity selector & QR cards; charity verification upload; accessibility.
- **Haroon, second half:** shop pin, photo posting (free-text category + details) & one slot per bag; atomic multi-bag `ClaimService`, `DonationService` & `PickupService` transactions; Admin Portal (charity document review & shop enable/disable `Switch`); `firestore.rules` & Spark-plan architecture; live rules deployment & tests.
- **Both, closing:** demonstrate the full four-role handoff on real Android phones, explain automated verification results honestly, and note any remaining emulator/device checks.
