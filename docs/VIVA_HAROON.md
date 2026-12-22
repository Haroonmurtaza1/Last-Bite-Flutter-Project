# Haroon: viva preparation

## Your part in one minute

“I explain the shop workflow and Firebase data safety. A shop sets its city and drags a map pin to its entrance, then posts an offer with a required photo, price, quantity and pickup window. Each physical bag becomes one stock slot. A customer claim or charity claim changes one available slot in a transaction. The shop can convert only unreserved bags to free donations. At pickup the shop scans a one-time QR token. Firestore rules check roles and ownership, while the dashboard counts collected slots.”

## Screens and commands to demonstrate

1. Start the local Auth and Firestore emulators and run `npm.cmd run seed:demo` using `docs/TEAM_RUN_MANUAL.md`. The seed creates five accounts and two photo offers; it never writes to live Firebase.
2. Sign in as `shop.lahore@lastbite.example`. Open **Edit shop**, drag the pin, save it and open **View in Google Maps**. Explain why OpenStreetMap is the in-app picker and Google Maps is an external link.
3. Tap **Post bags**. Take or choose a photo, show its preview, enter quantity and a future pickup window, and post. Show that stock appears in **Offers**.
4. After Subhan reserves one bag, show the reduced available count. Scan the QR or paste its code, then show a collected sale in **Dashboard**. Scan the same code again and show rejection.
5. Convert available paid bags to free, then let Subhan claim as the approved charity. Confirm charity pickup and show the collected donation count.

## Code and data you should know

- `lib/features/shops/shop_home.dart`: shop profile, photo picker/compression, offer form, offer counts, donation action, scanner and dashboard.
- `lib/features/shops/shop_pin_picker.dart` and `lib/features/shops/shop_service.dart`: draggable OpenStreetMap pin and saved city/coordinates.
- `lib/features/bags/offer_service.dart`: one batch creates the bag, JPEG image and all paid slots.
- `lib/features/claims/claim_service.dart`: transaction claims a free or paid slot and creates a random token.
- `lib/features/donations/donation_service.dart`: transaction converts only available paid slots.
- `lib/features/pickups/pickup_service.dart`: transaction checks ownership, token and reserved state, then marks collected once.
- `firestore.rules`: role and ownership checks, slot transitions and 160 KiB JPEG limit. `test/firestore_rules.test.mjs` checks the important denials and race cases.

## Likely questions and short answers

**Why one slot for each bag?** Each physical bag has one state: available, reserved or collected. This avoids an unreliable client-side quantity counter.

**What if two customers claim the last slot?** Both may read it initially, but the transaction rereads its current state. Only one can change it from available to reserved.

**Why are offer, image and slots in one batch?** The post succeeds as a complete offer or fails without a partial bag. Rules also require the image when a new bag is created.

**Why store a photo in Firestore?** The Spark constraint excludes Firebase Cloud Storage. The app compresses to a small JPEG, stores it separately from the main offer document and enforces 160 KiB in rules. It is a course-demo solution, not a large-scale media design.

**Can a charity claim a paid bag?** No. `ClaimService` selects the free mode for charity, and Firestore rules enforce the approved-charity role and free-slot transition.

**Can the same QR be used twice?** No. The first valid scan changes reserved to collected. The next scan fails the state check.

**Are Google Maps and Firebase the same service?** No. LastBite opens a Google Maps URL for viewing or directions; its own offer, image, user and stock records stay in Firestore.

**What happens without internet?** A cached screen may show old data, but posting, claiming, donation conversion and pickup confirmation need the server. Do not describe them as offline operations.

## Be ready to say what is unverified

The Firestore rule suite passed 13 tests, the local seed ran, and the debug APK built. Camera/gallery, pin dragging, Google Maps handoff and the complete three-role Android demo still need device inspection. Lead those shop and Firebase checks in `docs/TESTING.md`; live rules deployment belongs to the project owner.
