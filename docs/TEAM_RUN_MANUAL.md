# LastBite run manual for a teammate

This guide runs the Android app with local sample data. The local Auth and Firestore emulators use the same project ID as the Android configuration, but keep their data on your laptop. No live Firebase data is changed by the seed command.

## Laptop setup

1. Install Flutter 3.50 or a compatible stable version, Android Studio with an Android SDK, Node.js, and Java. Open a PowerShell window in this project folder.
2. Run `flutter doctor` and resolve Android toolchain errors. Accept Android SDK licences if prompted.
3. Run `flutter pub get` and `npm ci`.
4. Create and boot an Android virtual device in Android Studio, or connect an Android phone with USB debugging enabled. Check `flutter devices`.

## Run the local demo

Open **terminal 1** in this folder and leave it running:

```powershell
.\node_modules\.bin\firebase.cmd emulators:start --project lastbite-3d900 --only auth,firestore
```

Open **terminal 2** and seed the local emulators:

```powershell
$env:LASTBITE_DEMO_PASSWORD = Read-Host 'Choose a local demo password (12+ characters)'
npm.cmd run seed:demo
```

The seed creates two shops, two customers, one approved charity, and photo offers in Lahore and Karachi. Rerunning it refreshes those demo offers and resets their five stock slots; do not rerun it in the middle of a pickup demo. The illustrative photos in `assets/demo` are AI-generated and are not real shop inventory.

For an **Android emulator**, run:

```powershell
flutter run --dart-define=USE_FIREBASE_EMULATORS=true
```

For a **physical Android phone connected by USB debugging**, keep the emulators bound to the laptop's loopback interface and forward the two ports with `adb reverse`. Then run:

```powershell
adb reverse tcp:8080 tcp:8080
adb reverse tcp:9099 tcp:9099
flutter run -d YOUR_DEVICE_ID --dart-define=USE_FIREBASE_EMULATORS=true --dart-define=EMULATOR_HOST=127.0.0.1
```

The emulators listen only on `127.0.0.1`. `adb reverse` makes the phone's `127.0.0.1` ports reach the laptop securely over USB. If the app cannot connect, check the USB connection, both reverse commands, and terminal 1. The default `10.0.2.2` works only for the Android emulator.

## Demo accounts

All five local accounts use the password you chose in terminal 2. Keep it on your laptop; it is only for the local Auth emulator. If you rerun the seed against the same emulator data, use the same password.

| Role | Email | City |
| --- | --- | --- |
| Shop | `shop.lahore@lastbite.example` | Lahore |
| Shop | `shop.karachi@lastbite.example` | Karachi |
| Customer | `customer.lahore@lastbite.example` | Lahore |
| Customer | `customer.karachi@lastbite.example` | Karachi |
| Approved charity | `charity@lastbite.example` | Lahore |

Sign in as the Lahore customer to see the Lahore bakery offer. The Karachi offer must stay out of that customer's list. Sign in as the Karachi customer to see the Karachi offer. To demonstrate donation, sign in as the Lahore shop, convert available paid bags to free, then sign in as the charity and claim one. Use a second device to scan the QR, or copy its code and paste it into the shop scanner on one device. Repeating the scan must fail.

To test a new shop post, sign in as a shop, edit the city and map pin if needed, tap **Post bags**, take or choose a bag photo, set a future pickup window, and post. New offers require a photo. **View in Google Maps** and **Get directions** open outside the app and need an installed maps app or browser.

## Live Firebase mode and checks

Running `flutter run` without the emulator flag uses the configured `lastbite-3d900` Firebase project. The local demo seed does not appear there. The project owner must deploy the updated Firestore rules before live use; follow `docs/FIREBASE_SETUP.md`. Do not put service account credentials in this repository.

Before a presentation, run `flutter analyze`, `flutter test`, and `npm.cmd run test:rules`. Then follow `docs/TESTING.md` on a device. If Firebase initialization fails, the app shows its setup screen with a link to the setup guide.
