# LastBite

LastBite is an Android-first Flutter course app for discounted end-of-day food bags, shop-led charity donations, and in-app admin moderation—built on the **Firebase Spark (no-cost)** plan (`lastbite-3d900`).

## Main Features

- **Customer:** City-filtered offer list (hiding disabled shops), dynamic category chips, bag photos & **"What's included"** details, favourites, live GPS distances (`Geolocator.getPositionStream()`), in-app OpenStreetMap + free OSRM route preview (plus external Google Maps turn-by-turn directions), clamped multi-bag quantity selector (`1..available`) with atomic transactions, per-bag QR cards, pickup history, and local pickup reminders.
- **Shop:** Profile with draggable OpenStreetMap pin, required compressed JPEG photo (`<= 160 KiB`), free-text food category & bag details, live slot counts, manual donation conversion, camera/manual QR scanner with duplicate rejection, collected-slot dashboard, and disabled-shop warning banner.
- **Charity:** Upload compressed JPEG verification document (`charityDocuments/{uid}`), view pending/rejected status & admin notes, auto-unlock free donations upon admin approval, and use the same multi-bag claim-and-QR pickup flow.
- **Admin Portal:** Review uploaded charity documents (pinch-to-zoom preview, approve/reject with optional note) and enable/disable any shop using a `Switch.adaptive` toggle.
- **Design & Branding:** SocialBrief-inspired Indigo/Paper/Ink/Lilac/Coral palette (light & dark themes), styled dropdowns/dialogs, and a custom electric-indigo Android launcher icon.

## Run

1. Install Flutter (stable) plus Android SDK and run `flutter doctor`.
2. Run `flutter pub get`.
3. Live Firestore rules & indexes are deployed to `lastbite-3d900` via `.\node_modules\.bin\firebase.cmd deploy --project lastbite-3d900 --only firestore`.
4. Run `flutter run` on an Android device or emulator (or download the APK from GitHub Releases).
5. Run `flutter analyze` and `flutter test` to verify locally (14 unit tests currently passing). For emulator rules tests, run `npm ci && npm run test:rules`.

## Documentation

- [Product specification](docs/PRODUCT.md)
- [Architecture & data contract](docs/ARCHITECTURE.md)
- [Visual design system](docs/DESIGN.md)
- [Testing guide](docs/TESTING.md)
- [Demo walkthrough](docs/DEMO_WALKTHROUGH.md)
- [Project report](docs/PROJECT_REPORT.md)
- [Team work split](docs/TEAM_WORK_SPLIT.md)

## Public repository safety

The Firebase Android API key and app ID in this repository identify the client; they are not service-account credentials. Do not commit service-account JSON, signing keys, `.env` files, local Android paths, emulator exports, or `.docx` documents.
