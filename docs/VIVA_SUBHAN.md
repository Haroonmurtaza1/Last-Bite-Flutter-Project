# Subhan: viva preparation

## Your part in one minute

“I explain the customer and charity side and the Flutter user experience. A customer selects a city and sees only that city's offers in a list. Each row shows a bag photo, price, pickup time and stock. The customer can filter, save a favourite, reserve an available bag and show a QR code. An approved charity sees free offers and follows the same pickup process. The app uses a consistent theme, clear states and small animations. Google Maps directions open outside the app.”

## Screens to demonstrate

1. Sign in as `customer.lahore@lastbite.example` using the local demo password in `docs/TEAM_RUN_MANUAL.md`. Show that Lahore Bakery appears and Karachi Kitchen does not.
2. Open **Profile**, change the city to Karachi, save, and show that the offer list changes. Explain that GPS can suggest a city, but permission is not required.
3. Open an offer and point to the photo, pickup window, price, **Get directions**, and **Reserve bag**. Reserve and show the QR only after the claim succeeds.
4. Open **My pickups** and explain that the QR is still available there. After Haroon converts free stock, show the approved charity's claim and pickup view.
5. Deny location permission and show that the city list still works. If a device is available, check 360 dp width, larger system text, dark theme and reduced motion.

## Code you should know

- `lib/main.dart`: Firebase setup guard, sign-in, role routing, city profile and role-screen entrance animation.
- `lib/features/customer/customer_home.dart`: available-offer streams, `sameCity` filtering, list cards, favourites, reservation button, history and QR.
- `lib/core/models.dart`: `normalizeCity` and `sameCity`. They ignore case and repeated spaces; different spellings still need user correction.
- `lib/core/bag_image.dart`: show the Firestore image or a category fallback for an older offer.
- `lib/core/map_links.dart`: construct external Google Maps view and directions URLs.
- `lib/core/theme.dart`: leaf, chalk and wheat colours, type, cards and 48 dp controls.

## Likely questions and short answers

**Why a list instead of a customer map?** A list keeps photo, price, pickup time and remaining quantity together. The customer can still open directions for a chosen shop.

**How is the city decided?** The customer enters it in the profile. GPS may suggest one. The app compares it with the shop city after trimming spaces and ignoring case. This is a discovery filter, not a Firestore security boundary.

**What if GPS is denied?** The typed city still filters offers. Distance chips are available only when a device position exists.

**Why does the QR appear only after reservation?** The QR contains a token from a successful claim. Showing one before the Firestore transaction succeeds would mislead the customer.

**What if a photo is missing?** New offers require a photo. An older offer may have no `bagImages` document, so the UI shows a category fallback.

**What does “real time” mean here?** Firestore streams update displayed offers and stock when the server data changes. The customer GPS position is taken when the screen loads; the app does not track a live route inside LastBite.

**How do animations stay accessible?** The short entrance and card motion stop when the device requests reduced motion. Buttons still have ordinary Material feedback.

## Be ready to say what is unverified

Automated Flutter tests and analysis passed, and a debug APK built. The current APK has not been visually checked on a device in this workspace. You should lead the customer, charity, city and accessibility checks in `docs/TESTING.md` before claiming a complete demo.
