# LastBite product specification

## Goal and roles

A shop posts discounted end-of-day food bags. A customer reserves one online and shows a QR code at pickup. The shop scans it to record collection. The shop can convert unreserved bags into free offers; an approved charity claims and collects one through the same QR process.

| Role | Screens OpenCode must finish | Actions |
| --- | --- | --- |
| Customer | Nearby offers, offer detail, my pickups, favourites, profile | Filter, reserve, show QR, view history |
| Shop | Shop profile, offers, new offer, offer detail, scanner, dashboard | Post, view stock, donate available bags, confirm pickup |
| Charity | Donation offers, verification upload, offer detail, my pickups, profile | Upload document, claim free bag, show QR, view history |
| Admin | Admin portal (Charities & Shops tabs), charity review detail | Review uploaded charity documents, approve/reject charities, disable/enable shops |

Auth and role waiting screens already have a basic shell. Admin accounts are promoted manually by setting `role: "admin"` on `users/{uid}` in the Firebase console (public signup cannot create an admin account). Charities upload a compressed JPEG verification document (at most 160 KiB, stored in `charityDocuments/{uid}` for the Spark plan); admins review it in the in-app Admin portal and approve or reject with an optional note. Until approved, the charity sees the verification screen and cannot claim. Admins can also disable any shop, hiding its offers and blocking new posts and claims.

## Workflow rules

1. A shop enters name, hours, city and location, then posts a required bag photo, free-text food category, optional bag details (what is included in the bag), original value, cash price, quantity (1–50) and future pickup window. One stock slot is created per physical bag.
2. Customer reservation requires internet. Customers can choose a quantity clamped to the live available stock and claim multiple bags atomically in one transaction. One QR code is issued per bag slot only after the transaction succeeds. If stock changes, refresh and adjust quantity.
3. Shop pickup requires internet. The shop scans the exact QR and confirms a reserved slot once. Cash changes hands at the shop; confirmed customer pickups are used for the income estimate.
4. Donation converts only available paid slots into free slots. Existing customer claims remain paid.
5. An approved charity claims a free slot online and follows the same pickup process.
6. An offer can be closed; no cancellation, no-show recovery, partial pickup or automatic expiry is part of the MVP.

Customers choose a city and see only offers from shops in that city in a list. GPS may suggest a city, update distances live, and order offers by distance when permitted; the list remains usable when permission is denied. Shops choose a location by dragging a pin on OpenStreetMap. Customers and charities can preview their live GPS location and a free OSRM road route on OpenStreetMap in the app, or open Google Maps externally for turn-by-turn directions. Bag photos are compressed JPEGs in Firestore for this Spark-plan demo; older offers show a category fallback. Distance is approximate straight-line distance in lists and road distance/ETA in the live map preview. Local reminders work only on the device where scheduled. Previously viewed content can be read from Firestore cache; claims and scans require internet.

Out of scope: online payments, delivery, Cloud Storage, paid maps, automatic push alerts, server-timed donations and offline claims.
