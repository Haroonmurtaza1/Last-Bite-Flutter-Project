# LastBite project report

## Project overview

LastBite is an Android-first Flutter course app for reducing end-of-day food waste on the **Firebase Spark (no-cost)** plan (`lastbite-3d900`). Shops post discounted surplus food bags with photos, custom categories, and item descriptions; customers reserve one or more bags atomically for cash pickup; unapproved charities upload verification documents for in-app admin review and claim free converted donations; and admins can review charities and enable/disable any shop.

## Features implemented

| Area | Current behavior |
| --- | --- |
| Customer | City-filtered offers (hiding disabled shops), dynamic category chips, bag photos & included details box, favourites, live GPS distances (`Geolocator.getPositionStream()`), in-app OpenStreetMap + free OSRM route preview (`LiveDirectionsMap`) + external Google Maps fallback, clamped multi-bag quantity selector (`1..available`), per-bag QR cards, pickup history, local reminders |
| Shop | Profile with draggable indigo OpenStreetMap pin, required compressed JPEG photo (`<= 160 KiB`), free-text food category & bag details (`<= 300` chars), live slot counts, manual donation conversion, camera/manual QR scanner, collected-slot dashboard, disabled-shop warning banner |
| Charity | Upload compressed JPEG verification document (`charityDocuments/{uid}`), view pending/rejected status & admin note, auto-unlock free donations on approval, same atomic multi-bag claim & QR flow |
| Admin | Two-tab **Admin portal** (**Charities**: review uploaded docs with pinch-to-zoom, approve/reject with notes; **Shops**: enable/disable any shop via `Switch.adaptive` toggle with confirmation dialog) |
| Visual Design & Branding | SocialBrief-inspired Indigo/Paper/Ink/Lilac/Coral palette (light & dark themes), flat 1 px borders, styled dropdowns/dialogs, custom full-bleed indigo LastBite Android launcher icon across all 5 `mipmap-*` densities |
| Data protection & Spark | 6 Firestore collections, role/ownership/`activeShop()`/160 KiB JPEG security rules **deployed live** to `lastbite-3d900`, transactional claims/donations/pickups, no Cloud Storage, Cloud Functions, or paid map SDKs |

## Verification completed

- `firebase.cmd deploy --project lastbite-3d900 --only firestore`: **Deploy complete** (compiled and released latest `firestore.rules` and `firestore.indexes.json` live, resolving all `PERMISSION_DENIED` errors).
- `flutter pub get`: **succeeded** (registered `assets/icon/app_icon.png`).
- `flutter analyze`: **No issues found!**
- `flutter test --no-pub`: **14 passed** (covering `PickupCode`, custom `OfferDraft` category & `details`, `normalizeCity`/`sameCity`, `map_links`, `availableSlotCountsByBag`, `ShopDashboardSummary`, `ReminderService`, `osrmRouteUri`/`parseOsrmRoute`, `UserRole.admin`/`CharityDocumentDraft`, and `clampClaimQuantity`).
- Release APK build (`flutter build apk --release`): succeeded earlier (`72.6 MB`) prior to the latest multi-bag quantity selector and admin `Switch` toggle; rebuild recommended for the next release (`v1.2.0`).

## Remaining work

- Rebuild and publish the updated release APK (`v1.2.0`) including the multi-bag quantity selector and admin shop `Switch` toggle.
- Run `npm.cmd run test:rules` against a running local Firestore emulator to verify the newly added rules tests (`admin`, `charityDocuments`, `disabled` shops, custom category/`details`, legacy profile update).
- Complete final live Android verification across two phones (360 dp, large text, light/dark, reduced motion, denied GPS, OSRM offline fallback, multi-bag claim & scan, charity document review, shop toggle).

## Documentation

- Public docs: `docs/PRODUCT.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN.md`, `docs/TESTING.md`, `docs/DEMO_WALKTHROUGH.md`, and `docs/TEAM_WORK_SPLIT.md`.
