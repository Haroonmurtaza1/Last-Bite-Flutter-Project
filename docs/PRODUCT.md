# LastBite product specification

## Goal and roles

A shop posts discounted end-of-day food bags. A customer reserves one online and shows a QR code at pickup. The shop scans it to record collection. The shop can convert unreserved bags into free offers; an approved charity claims and collects one through the same QR process.

| Role | Screens OpenCode must finish | Actions |
| --- | --- | --- |
| Customer | Nearby offers, offer detail, my pickups, favourites, profile | Filter, reserve, show QR, view history |
| Shop | Shop profile, offers, new offer, offer detail, scanner, dashboard | Post, view stock, donate available bags, confirm pickup |
| Charity | Donation offers, offer detail, my pickups, profile | Claim free bag, show QR, view history |

Auth and role waiting screens already have a basic shell. The admin approves a charity by setting `charityApproved: true` in its `users/{uid}` document using the Firebase console. Until then, the charity sees a waiting screen and cannot claim.

## Workflow rules

1. A shop enters name, hours, city and location, then posts a required bag photo, category, original value, cash price, quantity (1–50) and future pickup window. One stock slot is created per physical bag.
2. Customer reservation requires internet. The QR appears only after a successful transaction. If stock changes, refresh and choose another available bag.
3. Shop pickup requires internet. The shop scans the exact QR and confirms a reserved slot once. Cash changes hands at the shop; confirmed customer pickups are used for the income estimate.
4. Donation converts only available paid slots into free slots. Existing customer claims remain paid.
5. An approved charity claims a free slot online and follows the same pickup process.
6. An offer can be closed; no cancellation, no-show recovery, partial pickup or automatic expiry is part of the MVP.

Customers choose a city and see only offers from shops in that city in a list. GPS may suggest a city, update distances live, and order offers by distance when permitted; the list remains usable when permission is denied. Shops choose a location by dragging a pin on OpenStreetMap. Customers and charities can preview their live GPS location and a free OSRM road route on OpenStreetMap in the app, or open Google Maps externally for turn-by-turn directions. Bag photos are compressed JPEGs in Firestore for this Spark-plan demo; older offers show a category fallback. Distance is approximate straight-line distance in lists and road distance/ETA in the live map preview. Local reminders work only on the device where scheduled. Previously viewed content can be read from Firestore cache; claims and scans require internet.

Out of scope: online payments, delivery, Cloud Storage, paid maps, automatic push alerts, server-timed donations, offline claims and an admin dashboard.
