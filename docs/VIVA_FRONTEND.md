# Viva guide: Flutter frontend

## What the app shows

LastBite has three views based on the signed-in user's role. A customer sees a list of food bags in their selected city, filters it, reserves a bag, and shows a QR code. A shop posts bags with a photo, chooses its location by dragging a map pin, converts unsold bags to free donations, scans QR codes, and sees dashboard totals. An approved charity claims free bags and uses the same pickup process.

## How the Flutter UI works

- `lib/main.dart` initializes Firebase, shows a setup screen if configuration fails, watches sign-in, and routes each role to its home screen.
- `lib/core/theme.dart` keeps colours, type sizes, cards, inputs, and button styles consistent in light and dark themes.
- `lib/features/customer/customer_home.dart` builds the city-filtered list, offer details, filters, favourites, pickup history, and QR display. Firestore streams update stock counts as data changes.
- `lib/features/shops/shop_home.dart` contains the shop form, posting form, offer management, scanner, and dashboard.
- `lib/features/shops/shop_pin_picker.dart` uses OpenStreetMap. The shop drags a pin and saves latitude and longitude. Google Maps opens externally for viewing and directions.
- `lib/core/bag_image.dart` displays the uploaded bag photo. An old offer without an image shows a category fallback.

## Questions you may be asked

**Why is the customer screen a list?** The list puts photo, price, pickup time, and stock together. It also meets the requirement that customers do not browse offers on an in-app map.

**How does the city filter work?** Customers enter a city in their profile. Each shop also has a city. The UI compares normalized names, ignoring case and extra spaces. It then applies food, price, distance, and favourites filters. GPS can suggest a city, but permission is optional.

**Why are there two map experiences?** The shop needs an editable pin, so the app uses OpenStreetMap inside Flutter. View and directions links open Google Maps outside the app. This keeps the Firebase project on Spark without an embedded Google Maps SDK.

**How do photos work?** The shop takes or chooses a picture. The app removes image metadata, resizes and compresses it to a small JPEG, previews it, then passes it to `OfferService`. The offer, image, and stock slots are saved together.

**How is the design accessible?** The UI uses readable design tokens, 48 dp controls, plain action labels, loading and error messages, a usable list without location permission, and short motion that stops when reduced motion is requested.

**What remains to demonstrate?** Open the app on a 360 dp Android device, enlarge system text, deny location permission, switch light and dark themes, test slow connectivity, and run the full three-role pickup flow. Automated tests do not replace these device checks.
