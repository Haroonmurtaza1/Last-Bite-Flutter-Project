# LastBite

LastBite is an Android-first Flutter course app for discounted end-of-day food bags and shop-led charity donations. Read [the product specification](docs/PRODUCT.md) for the demo workflow.

## Run

1. Install Flutter 3.50 or a compatible stable version plus Android SDK API 37 and Android SDK Command-line Tools; run `flutter doctor` and confirm **No issues found**.
2. Run `flutter pub get`.
3. Review [Firebase setup](docs/FIREBASE_SETUP.md) before connecting to a live project. The checked-in Android Firebase files are public client configuration. The repository does not deploy rules automatically.
4. Run `flutter run` on an Android device or emulator.

The Android app is configured for Firebase project `lastbite-3d900`. Service account credentials are not part of the app. If Firebase initialization fails, the app displays a setup screen. For a safe local demo, use the [run manual](docs/TEAM_RUN_MANUAL.md) and the Auth and Firestore emulators. See [Testing](docs/TESTING.md) and [Demo walkthrough](docs/DEMO_WALKTHROUGH.md) for the three-role flow.

Run `npm ci && npm run test:rules` to verify Firestore rules locally with the emulator. The three-role UI and theme tokens are implemented, and the Android debug APK builds and launches on the Android emulator. Final verification remains pending manual execution of the three-role demo and live device checks in `docs/TASKS.md` (task 6).

The customer offer screen now uses a city-filtered list. New offers require a compressed bag photo; shop location uses a draggable OpenStreetMap pin and external Google Maps links for directions. The local Firebase emulators can be seeded with five demo accounts and two illustrated photo offers. See `docs/TEAM_RUN_MANUAL.md` for exact steps. The bundled demo images are AI-generated illustrations and do not depict real shops or exact bag contents.

For the two-member presentation, see `docs/TEAM_WORK_SPLIT.md`, `docs/VIVA_SUBHAN.md`, and `docs/VIVA_HAROON.md`. These assign presentation and remaining verification ownership; they do not assert who originally authored the existing code.

## Public repository safety

The Firebase Android API key and app ID in this repository identify the client; they are not service-account credentials. The live project's owner should restrict that key to the Firebase APIs and Android app, review Firestore rules, and monitor usage before distributing a live build. Do not commit service-account JSON, signing keys, `.env` files, local Android paths, emulator exports, or real user data. The local demo seed requires a password you choose at run time. See [security guidance](SECURITY.md) and the [GitHub release checklist](docs/GITHUB_RELEASE_CHECKLIST.md).

## OpenCode handoff

Give OpenCode this prompt with the folder open:

> Read `AGENTS.md`, then `docs/PRODUCT.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN.md`, `docs/FIREBASE_SETUP.md`, `docs/TASKS.md` and `docs/TESTING.md`. Implement the unchecked OpenCode tasks in `docs/TASKS.md` in order. Keep the existing Firestore schema, rules and core services. Run `flutter analyze`, `flutter test` and `npm run test:rules` after relevant changes. Report completed tasks, test results and blockers. Do not claim a complete app until the Android three-role demo passes.

The original and Spark-revised proposals remain in this workspace for reference. The Markdown specifications are the implementation source of truth.
