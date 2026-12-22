import { readFileSync } from 'node:fs';
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { Bytes, doc, setDoc, Timestamp } from 'firebase/firestore';

// The emulator must use the same project ID as the Android Firebase config.
// All writes below target localhost emulators, never Google services.
const projectId = 'lastbite-3d900';
const authBase = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts';

async function authUser(email, password) {
  async function request(action) {
    const response = await fetch(`${authBase}:${action}?key=demo-key`, {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ email, password, returnSecureToken: true }),
    });
    return { status: response.status, body: await response.json() };
  }
  let result = await request('signUp');
  if (result.body.error?.message === 'EMAIL_EXISTS') result = await request('signInWithPassword');
  if (!result.body.localId) throw new Error(`Auth emulator unavailable for ${email}: ${JSON.stringify(result.body)}`);
  return result.body.localId;
}

const accounts = [
  ['shop.lahore@lastbite.example', 'shop', 'Lahore', 'Lahore Bakery'],
  ['shop.karachi@lastbite.example', 'shop', 'Karachi', 'Karachi Kitchen'],
  ['customer.lahore@lastbite.example', 'customer', 'Lahore', 'Lahore Customer'],
  ['customer.karachi@lastbite.example', 'customer', 'Karachi', 'Karachi Customer'],
  ['charity@lastbite.example', 'charity', 'Lahore', 'Demo Charity'],
];
const password = process.env.LASTBITE_DEMO_PASSWORD;
if (!password || password.length < 12) {
  throw new Error('Set LASTBITE_DEMO_PASSWORD to a local demo password of at least 12 characters.');
}
const env = await initializeTestEnvironment({ projectId, firestore: {
  rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
  host: '127.0.0.1', port: 8080,
}});

try {
  const people = [];
  for (const [email, role, city, name] of accounts) {
    people.push({ uid: await authUser(email, password), email, role, city, name });
  }
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const now = Timestamp.now();
    for (const person of people) {
      await setDoc(doc(db, 'users', person.uid), {
        uid: person.uid, displayName: person.name, role: person.role,
        charityApproved: person.role === 'charity', favouriteShopIds: [],
        city: person.city, createdAt: now,
      });
    }
    const shopLahore = people[0].uid;
    const shopKarachi = people[1].uid;
    for (const [uid, name, city, address, lat, lng] of [
      [shopLahore, 'Lahore Bakery', 'Lahore', 'Gulberg', 31.5204, 74.3587],
      [shopKarachi, 'Karachi Kitchen', 'Karachi', 'Clifton', 24.8138, 67.0305],
    ]) {
      await setDoc(doc(db, 'shops', uid), { ownerUid: uid, name, city, address,
        openingHours: '9:00 AM–9:00 PM', lat, lng, createdAt: now });
    }
    for (const [id, shopId, category, image, price] of [
      ['demo-lahore-bakery', shopLahore, 'bakery', 'bakery.jpg', 300],
      ['demo-karachi-meal', shopKarachi, 'meals', 'meals.jpg', 350],
    ]) {
      await setDoc(doc(db, 'bags', id), { shopId, category, originalPricePkr: price * 2,
        pricePkr: price, quantity: 5,
        pickupStart: Timestamp.fromDate(new Date(Date.now() + 60 * 60 * 1000)),
        pickupEnd: Timestamp.fromDate(new Date(Date.now() + 3 * 60 * 60 * 1000)),
        closed: false, createdAt: now });
      const bytes = readFileSync(new URL(`../assets/demo/${image}`, import.meta.url));
      await setDoc(doc(db, 'bagImages', id), { bagId: id, shopId,
        mimeType: 'image/jpeg', bytes: Bytes.fromUint8Array(bytes), createdAt: now });
      for (let i = 1; i <= 5; i++) {
        await setDoc(doc(db, 'slots', `${id}-${i}`), { bagId: id, shopId,
          mode: 'paid', status: 'available', claimantUid: null, pickupToken: null,
          claimedAt: null, collectedAt: null });
      }
    }
  });
  console.log(`Seeded ${accounts.length} demo accounts and two photo offers. Use your local LASTBITE_DEMO_PASSWORD value to sign in.`);
} finally {
  await env.cleanup();
}
