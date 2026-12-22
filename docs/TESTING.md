# Checks and presentation script

Run `flutter pub get`, `flutter analyze`, `flutter test` and `npm run test:rules` after relevant changes. Unit tests cover offer validation and QR parsing; the Firebase emulator tests check rules and competing claims. Do not run destructive tests against the live project.

## Required emulator cases

- Customer cannot create a shop offer; charity cannot reserve paid stock; unapproved charity cannot claim free stock.
- Two customers try the final paid slot: exactly one succeeds.
- Reservation races with donation conversion: the slot is reserved paid or available free, never both.
- Another shop, a wrong token and a repeated scan cannot confirm pickup.
- Converting available stock does not alter a customer's existing claim.

## Android demo

1. Shop creates a profile and posts five bakery bags for a later pickup window.
2. Customer finds the offer, reserves one, shows QR; available paid count falls to four.
3. Shop scans QR; dashboard shows one collected sale.
4. Shop converts two available bags to free charity offers; customer claim stays paid.
5. Approved charity claims one free bag; shop scans QR; dashboard shows one donation.
6. Repeated scan is rejected. With connectivity off, cached views may display but Reserve requires internet.

Also inspect 360 dp layout, larger system text, denied location permission, light/dark themes and slow connection.

## New location and image checks

- Shop chooses a city, drags the map pin, saves it, and verifies the location through **View in Google Maps**.
- A new offer cannot be posted without a photo. Camera and gallery selection show a preview; a photo that cannot be reduced below 160 KiB shows a retry message.
- A Lahore customer sees Lahore offers only; switching the profile city to Karachi shows Karachi offers only. Denied GPS permission does not bypass the city filter.
- Photo, category fallback for older offers, and **Get directions** display on offer and pickup screens.
- Run `npm run seed:demo` against running Auth and Firestore emulators for repeatable data. Do not seed the live project.
