# Firebase Spark setup for LastBite

This guide connects the Android app to Firebase on the free Spark plan. For a demo without access to the live project, use the local emulators in `docs/TEAM_RUN_MANUAL.md`.

## 1. Create the Firebase project

1. Open [Firebase Console](https://console.firebase.google.com/) and sign in with your Google account.
2. Select **Add project** if you own a separate Firebase project. This checkout contains public Android client configuration for project `lastbite-3d900`; use a project you control for your own deployment.
3. Keep the project on **Spark (no-cost)**. Google Analytics is optional for this course demo.

## 2. Enable the two Firebase products

1. In the project, open **Security → Authentication → Sign-in method**. Enable **Email/Password** and save.
2. Open **Databases & Storage → Firestore → Create database**. Choose **Standard edition** and the default database, choose a nearby region, and select **Production mode**. Production mode blocks app access until this project's tested rules are deployed in step 4.

## 3. Connect the Android Flutter app

FlutterFire configuration is complete for Android package `com.lastbite.app.lastbite`; it generated `lib/firebase_options.dart` and `android/app/google-services.json`. For another checkout, run these commands in PowerShell:

```powershell
cd 'PATH_TO_YOUR_LASTBITE_CHECKOUT'
npm.cmd ci
$env:Path = (Join-Path (Get-Location) 'node_modules\.bin') + ';' + $env:Path
$lastBiteProjectId = 'YOUR_FIREBASE_PROJECT_ID'
firebase.cmd login
dart pub global activate flutterfire_cli
dart pub global run flutterfire_cli:flutterfire configure --project=$lastBiteProjectId --platforms=android
```

The Firebase login command opens your browser; sign in there yourself. FlutterFire should match or register the Android app with package ID `com.lastbite.app.lastbite` and generate Android configuration plus `lib/firebase_options.dart`. If FlutterFire asks for the Android package ID, use that exact value. Reconfiguring for a different project changes the public client files and the project mappings in `firebase.json`; review those changes before committing them. The local seed in `scripts/seed_demo.mjs` is tied to `lastbite-3d900` and would need its project ID updated for a different checkout.

## 4. Deploy this project's Firestore rules

From this project folder, deploy the tested rules and indexes:

```powershell
.\node_modules\.bin\firebase.cmd deploy --project $lastBiteProjectId --only firestore
```

This deploys `firestore.rules` and `firestore.indexes.json`. The current rules include city and required bag-image fields; their deployment status on the live project has not been verified here. Review the selected project ID in the CLI output before deploying. If FlutterFire changed `firebase.json`, make sure it still contains the `firestore` entry pointing to these two files.

## 5. Run and check

```powershell
flutter pub get
flutter run
```

`lib/main.dart` initializes Firebase with `DefaultFirebaseOptions.currentPlatform` from `lib/firebase_options.dart`. If the app shows **“needs Firebase setup”**, inspect the build output and client configuration before changing startup code.

Register a customer, shop and charity in the app. For the demo, the project admin opens the charity's `users/{uid}` document in Firestore Console and sets **only** `charityApproved` to `true`. This is a manual admin action; the charity cannot approve itself. Then follow `docs/TESTING.md`.

## Limits and local tests

Keep Cloud Storage and Cloud Functions disabled; the proposed workflow uses neither. Do not put service account keys in the mobile app. The generated Android and Dart client configuration files are part of this app; keep them with the project when sharing source with OpenCode or a teammate.

Run `npm.cmd run test:rules` to test the security rules against a local Firestore emulator. This test command uses the demo project and does not touch your live database.
