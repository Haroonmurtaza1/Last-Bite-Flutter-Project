# LastBite architecture and data contract

Flutter 3.50 / Dart 3.14, Android first. Riverpod supplies services. Widgets must not write stock documents directly. Firebase Authentication identifies users; Firestore holds records and provides mobile offline caching. Without Firebase configuration, the app shows a setup screen.

| Path | Fields |
| --- | --- |
| `users/{uid}` | `uid`, `displayName`, `role` (`customer`, `shop`, `charity`, `admin`), `charityApproved`, `charityReviewStatus`, `charityReviewNote`, `favouriteShopIds`, `city`, `createdAt` |
| `charityDocuments/{uid}` | `uid`, `documentTitle`, `mimeType` (`image/jpeg`), `bytes` (at most 160 KiB), `submittedAt` |
| `shops/{uid}` | `ownerUid`, `name`, `address`, `openingHours`, `city`, `lat`, `lng`, `disabled`, `createdAt` |
| `bags/{bagId}` | `shopId`, `category`, `details`, `originalPricePkr`, `pricePkr`, `quantity`, `pickupStart`, `pickupEnd`, `closed`, `createdAt` |
| `bagImages/{bagId}` | `bagId`, `shopId`, `mimeType` (`image/jpeg`), `bytes` (at most 160 KiB), `createdAt` |
| `slots/{slotId}` | `bagId`, `shopId`, `mode` (`paid`, `free`), `status` (`available`, `reserved`, `collected`), `claimantUid`, `pickupToken`, `claimedAt`, `collectedAt` |

Each slot is one bag and is the source of truth for availability, claims and pickups. `quantity` is the original count. Prices are integer PKR. The services in `lib/features` implement mutations:

- `OfferService.create` validates a draft and batch-creates the bag and its paid slots; `close` closes it.
- `ClaimService.reserve` / `reserveMultiple` and `claimDonation` / `claimDonations` find available slots, re-read them in one atomic transaction, and claim them with secure per-slot tokens (with `clampClaimQuantity` enforcing `1..available`, capped at 50). Contention can fail safely; the UI should refresh.
- `DonationService.convert` re-reads all selected slots in one transaction and converts available paid slots only. If one changed, nothing converts.
- `PickupService.confirm` parses `lastbite:<bagId>:<slotId>:<token>`, checks shop ownership and current state, and marks it collected once.
- `ShopService.saveProfile` creates or updates a shop profile.
- `AdminService` (`lib/features/admin/admin_service.dart`) uploads compressed JPEG charity verification documents (`charityDocuments/{uid}`), saves admin approve/reject decisions on `users/{uid}`, and toggles `shops/{uid}.disabled`. Admin accounts are promoted manually in the Firebase console (`role: "admin"`).
- `RouteService` (`lib/core/route_service.dart`) queries the free public OSRM driving route endpoint for `LiveDirectionsMap` (`lib/features/customer/live_directions_map.dart`), which combines live `Geolocator.getPositionStream()` updates with an OpenStreetMap route polyline and an external Google Maps fallback. No paid maps or Firestore schema changes are required.
- New offers require a compressed JPEG. `OfferService.create` writes the offer, its image and stock slots in one batch. Existing offers without images display a category fallback. City comparison trims and folds case in the UI; spelling variants are separate cities.

Firestore rules enforce role, approval, ownership and slot transitions. The token is readable only by the claimant and owning shop after reservation. Do not put a service account key in the app. Do not show QR until claim succeeds. Hide expired or closed offers from availability, and derive dashboard totals from collected slots. Income is an estimate based on their offer price, since cash is paid outside the app.

The Android client is configured for Firebase project `lastbite-3d900`. The repository contains client configuration, not service account credentials. OpenCode should build the remaining UI against these services, keep typed data at screen boundaries and add loading, success, empty and actionable error states.
