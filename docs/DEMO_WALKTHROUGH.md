# LastBite Demo Walkthrough

Concise end-to-end steps for the three-role Android demo on Firebase Spark (`lastbite-3d900`).

## Pre-Demo Accounts and One-Emulator Flow

Prepare three accounts via **Create an account** (**Account type**: `shop`, `customer`, `charity`) -> **Create account**.

When running the entire demo on **one Android emulator** (instead of scanning across two devices with **Open camera scanner**):

1. After claiming a bag as **Customer** or **Charity**, tap **Copy code for shop** under the QR code (`Pickup code copied` copies `lastbite:<bagId>:<slotId>:<token>`).
2. If you are on **Bag details**, navigate back to the home screen, tap **Profile** (top-right person icon in the app bar), and tap **Sign out**.
3. Sign in to the **Shop** account, tap **Scan QR** to open **Confirm pickup**, paste the code into **Pickup code**, and tap **Confirm code**.
4. Submit the same **Pickup code** a second time with **Confirm code** to demonstrate duplicate-pickup rejection.

## 1. Shop Profile and Offer

1. Sign in as the **Shop** account (**Your shop**).
2. On first sign-in (or via **Edit shop**), complete **Shop profile** (**Shop name**, **Address**, **Opening hours**, and **Use current location** or manual **Latitude** / **Longitude**) and tap **Save shop**.
3. Tap **Post bags**, choose **Food category** (`Bakery`, `Meals`, or `Sweets`), enter **Original value (Rs)**, **Cash price (Rs)**, **Number of bags (1–50)** (for example, `5`), set **Pickup starts** / **Pickup ends** in the future, and tap **Post offer**.
4. Under the **Offers** tab (next to **Dashboard**), confirm the new offer card shows `Open` and `5 for sale · 0 free · 0 reserved · 0 collected`.
5. On one emulator, tap **Profile** -> **Sign out**.

## 2. Customer Reservation and QR

1. Sign in as the **Customer** account (**Find food**), which shows the **Available** and **My pickups** tabs.
2. In **Available** (**List** or **Map** view), find the posted offer and tap **View bag** to open **Bag details**.
3. Confirm availability (`5 bags available`) and tap **Reserve bag**.
4. Confirm the QR code appears immediately on **Bag details** (`Reserved. Show this QR code at the shop.`) along with **Copy code for shop**.
5. Navigate back and open the **My pickups** tab: confirm the reservation card shows **Ready for pickup** with the QR code and **Copy code for shop** displayed inline.
6. For a one-emulator demo, tap **Copy code for shop**, then tap **Profile** -> **Sign out**.

## 3. Shop Pickup Confirmation

1. Sign in as the **Shop** account and tap **Scan QR** to open **Confirm pickup**.
2. **One-emulator flow:** paste the copied code into **Pickup code** and tap **Confirm code** (on two physical devices, tap **Open camera scanner** and scan the customer's QR).
3. Confirm the message `Pickup confirmed. This code cannot be used again.` appears.
4. Go back to **Your shop**:
   - Under **Offers**, confirm live counts update (for example, `4 for sale · 0 free · 0 reserved · 1 collected`).
   - Open the **Dashboard** tab and confirm **Collected sales** shows `1` (with **Estimated cash income** and **Recent pickups** updated).

## 4. Manual Donation Conversion

1. Still signed in as **Shop**, open the **Offers** tab and locate the open offer with unreserved paid bags (`for sale`).
2. Tap **Donate available bags** to open the **Donate bags** dialog (`<N> unreserved paid bags available.`).
3. Enter the quantity in **How many?** (for example, `2`) and tap **Convert to free**.
4. Confirm the offer card counts update immediately to show those slots as `free` instead of `for sale` (for example, `2 for sale · 2 free`), while any uncollected customer reservations remain paid.
5. On one emulator, tap **Profile** -> **Sign out**.

## 5. Firestore Console Charity Approval

1. Sign in (or register) as the **Charity** account.
2. Before approval, the app shows **Approval pending** (`Your charity account is waiting for approval. Ask the project admin to approve it. This screen updates automatically.`). There is no in-app verification request or separate `charities` collection.
3. In **Firebase Console** -> **Firestore Database**, open the `users` collection and select `users/{uid}` for the charity user (match the email/UID from **Firebase Console** -> **Authentication** if needed).
4. Update `charityApproved` from `false` to `true` and save.
5. Return to the app: the live profile stream updates automatically to **Charity donations** with the **Available** and **My pickups** tabs.

## 6. Charity Claim and Pickup

1. On the approved **Charity** account (**Charity donations**), stay on the **Available** tab, find the `Free donation` offer, and tap **View bag**.
2. On **Bag details**, tap **Claim donation**.
3. Confirm the pickup QR code and **Copy code for shop** appear immediately on **Bag details**, and also appear inline under the **My pickups** tab (**Ready for pickup**).
4. **One-emulator flow:** tap **Copy code for shop**, tap **Profile** -> **Sign out**, and sign in as the **Shop** account.
5. On **Your shop**, tap **Scan QR** -> **Confirm pickup**, paste the charity code into **Pickup code**, and tap **Confirm code** (or scan with **Open camera scanner** on two devices).
6. Confirm `Pickup confirmed. This code cannot be used again.` appears, then open **Dashboard** and verify **Collected donations** increments to `1` (with `Donation` listed under **Recent pickups**).

## 7. Repeated Scan Rejection

1. While still on **Confirm pickup** as **Shop** (or by tapping **Scan QR** again and pasting the already-collected customer or charity code into **Pickup code**), tap **Confirm code** a second time.
2. Confirm the pickup is rejected with `This code is invalid or has already been used.`
3. Check **Offers** and **Dashboard** to confirm no duplicate sale or donation was recorded.
