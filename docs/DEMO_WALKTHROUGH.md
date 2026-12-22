# LastBite Demo Walkthrough

End-to-end steps for the four-role Android demo on Firebase Spark (`lastbite-3d900`, rules deployed).

## Pre-Demo Accounts

1. Create accounts in the app via **Create an account** (**Account type**: `Customer`, `Shop`, or `Charity`).
2. Promote one account to **Admin** in Firebase Console → **Firestore Database → `users/{uid}`** by changing `role` to `"admin"`. (Public signup intentionally cannot create an admin account.)

## 1. Shop Profile and Posting (Free-text Category + Bag Details)

1. Sign in as **Shop** (**Your shop**).
2. Complete **Shop profile** (**Shop name**, **Address**, **Opening hours**, **City**, and drag the indigo OpenStreetMap pin via **Edit shop**). Verify via **View in Google Maps**.
3. Tap **Post bags**:
   - Capture or pick a bag photo (compressed JPEG `<= 160 KiB`).
   - Type a **Food category** (e.g., `Bakery`, `Fast Food`, or `Desi Meals`).
   - Fill **What is included in the bag?** (e.g., `2 croissants, 1 bread loaf, 3 brownies`).
   - Enter **Original value (Rs)**, **Cash price (Rs)**, **Number of bags (1–50)** (e.g., `5`), and future **Pickup starts** / **Pickup ends**.
   - Tap **Post offer**.
4. Confirm **Offers** shows `Open` and `5 for sale · 0 free · 0 reserved · 0 collected` with the bag details shown.

## 2. Customer Discovery, Live Map & Multi-Bag Claim

1. Sign in as **Customer** (**Find food**). Notice only offers from active shops in your city appear, with dynamic category filter chips.
2. Open an offer (**View bag**) to show the photo, **"What's included"** lilac box, **Live map**, and **Get directions**.
3. Tap **Live map** to show your live blue GPS dot, the free OSRM driving route line + distance/ETA (or straight-line fallback if offline), and the **Google Maps** button.
4. Use the `−  1  +` **Quantity** selector (notice it stops at live `availableCount`). Select e.g. `2` bags and tap **Reserve 2 bags · Rs ...**.
5. Confirm **Bag 1 of 2** and **Bag 2 of 2** QR cards appear after the atomic transaction succeeds. Each QR also appears in **My pickups**.

## 3. Shop Pickup Confirmation & Duplicate Rejection

1. Sign in as **Shop**, tap **Scan QR**, and scan (or paste the copied code for) **Bag 1 of 2**.
2. Confirm `Pickup confirmed. This code cannot be used again.` and verify **Dashboard** increments **Collected sales** and estimated cash income.
3. Submit the exact same code a second time to verify duplicate rejection (`This code is invalid or has already been used.`).

## 4. Manual Donation Conversion

1. On **Shop → Offers**, tap **Donate available bags**, enter e.g. `2`, and tap **Convert to free**.
2. Confirm remaining paid slots convert to `free` while uncollected customer reservations remain `paid`.

## 5. Charity Document Upload & Admin Portal Review

1. Sign in as **Charity** (unapproved). Show the verification upload screen: enter a title (e.g. `NGO Registration Certificate`), capture/pick a photo, and tap **Submit document**.
2. Sign in as **Admin** (**Admin portal**).
   - Open **Charities** → tap **Review** on the charity → pinch-to-zoom the uploaded document → add an optional review note → tap **Approve charity** (or test **Reject** to verify the rejection note appears on the charity screen).
3. Return to **Charity**: the screen unlocks **Charity donations** automatically. Claim 1 or more free donations using the same quantity selector & QR flow, then confirm pickup as **Shop** and verify **Collected donations** updates on the **Dashboard**.

## 6. Admin Shop Disable/Enable Toggle

1. On **Admin portal → Shops**, toggle a shop's `Switch.adaptive` **OFF** and confirm the dialog.
2. Verify the shop shows the red **Disabled** chip and warning banner (with **Post bags** disabled) and its offers disappear from customer/charity lists.
3. Toggle the switch back **ON** to restore the shop immediately.
