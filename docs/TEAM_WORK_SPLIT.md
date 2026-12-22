# LastBite work split: Subhan and Haroon

This is an ownership and presentation plan from this point forward. It assigns who will maintain, test, and explain each part; it does not claim who originally wrote the existing code.

| Member | Owns and explains | Main code and documents | Remaining checks to lead |
| --- | --- | --- | --- |
| **Subhan** | Customer and charity experience, auth/profile screens, city-only offer list, filters, favourites, QR display, Google Maps directions, theme and animations | `lib/main.dart`, `lib/features/customer/customer_home.dart`, `lib/core/theme.dart`, `lib/core/map_links.dart`, `lib/core/bag_image.dart`, `docs/DESIGN.md` | Test Lahore versus Karachi results; denied GPS; directions; 360 dp, large text, light/dark and reduced motion; customer and charity screens |
| **Haroon** | Shop workflow, photo posting, draggable shop pin, offer/slot services, Firebase rules, local seed and deployment handoff | `lib/features/shops/`, `lib/features/bags/offer_service.dart`, `lib/features/claims/`, `lib/features/donations/`, `lib/features/pickups/`, `firestore.rules`, `test/firestore_rules.test.mjs`, `scripts/seed_demo.mjs` | Test camera/gallery and image-size error; saved pin; posting, donation, scanning and duplicate rejection; run the emulator rules and seed |

## Shared handoff

1. Haroon starts Auth and Firestore emulators and seeds the five demo accounts using `docs/TEAM_RUN_MANUAL.md`. He confirms the shop can post a bag with a photo and that stock counts update.
2. Subhan signs in as the Lahore and Karachi customers and checks city isolation, photo display, reservation, QR, and directions. He signs in as the approved charity after Haroon converts free stock.
3. Together, run the complete script in `docs/TESTING.md`: Subhan presents the customer and charity screens; Haroon presents shop posting, conversion, scanner, dashboard, and the repeated-scan rejection.
4. Both run `flutter analyze`, `flutter test`, and `npm.cmd run test:rules` after their changes. Record commands, results, unresolved issues and the next task in `docs/PROJECT_REPORT.md`. Only the project owner deploys updated rules to the live Firebase project.

## Presentation order

- **Subhan, first half:** problem and three roles; customer city selection and list; offer photo and pickup ticket; reservation and QR; charity view; UI design and accessibility.
- **Haroon, second half:** shop pin and photo posting; one slot per bag; Firestore transaction and rules; donation; QR scan and dashboard; Spark and local emulator demo.
- **Both, closing:** show the full three-role handoff, explain current verification honestly, and state any remaining device checks. Do not say the app is fully complete until the three-role Android demo passes.
