# Viva guide: Firebase and backend

## Main data collections

`users/{uid}` stores role, name, charity approval, favourite shop IDs, and city. `shops/{uid}` stores the shop name, address, hours, city, and map coordinates. `bags/{bagId}` stores one offer and its pickup window. `bagImages/{bagId}` stores one small JPEG. `slots/{slotId}` stores one physical bag and is the source of truth for availability.

## How an offer and pickup work

1. A shop signs in through Firebase Authentication and saves a shop profile.
2. `OfferService.create` checks the draft, then writes the bag, its JPEG image, and one paid slot per physical bag in a Firestore batch. A failed batch leaves no partial offer.
3. `ClaimService.reserve` finds an available paid slot. It rereads the offer and slot inside a transaction, marks the slot reserved, and creates a random pickup token. Approved charities use the same approach for free slots.
4. The app shows the QR only after the claim succeeds. Its value contains the bag ID, slot ID, and token.
5. `PickupService.confirm` checks the owning shop, slot state, and token in a transaction. It marks the slot collected once. A repeated or wrong scan fails.
6. `DonationService.convert` changes only available paid slots to free. Existing customer reservations remain paid. The dashboard derives totals from collected slots, not a manually maintained counter.

## Why the rules matter

Firestore rules limit who can create shops and offers, who can claim paid or free stock, and which shop can confirm a pickup. A charity cannot approve itself. Only the owning shop can create its bag image, and the image must be JPEG bytes no larger than 160 KiB. Customer-facing city filtering is a UI rule; it is not a Firestore privacy boundary.

## Spark and test data

The app uses Firebase Authentication and Firestore on Spark. Cloud Storage is not used. Small compressed images live in separate Firestore documents for this course demo; this is not a large-scale image service. The local seed runs against Auth and Firestore emulators with the same project ID as the app. It does not write to the live Firebase database.

## Questions you may be asked

**Why one slot per bag?** It makes each claim and pickup an atomic state change and avoids a client-side stock counter.

**What happens if two customers claim the final bag?** A transaction rereads the slot. Only one can commit the change from available to reserved.

**What happens offline?** Cached screens may still show previously read data, but claims, donations, and scans require a server connection.

**How are photos limited?** The client compresses before posting, the model rejects missing or oversized bytes, and Firestore rules enforce the stored size and type.

**Why not Firebase Storage?** Cloud Storage requires a Blaze plan. The course constraint is Spark, so the app stores only small JPEGs in Firestore.
