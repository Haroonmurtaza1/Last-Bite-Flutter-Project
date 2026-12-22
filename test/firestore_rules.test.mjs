import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import assert from 'node:assert/strict';
import { initializeTestEnvironment, assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { Bytes, collection, doc, getDoc, getDocs, query, runTransaction, setDoc, updateDoc, serverTimestamp, Timestamp, where, writeBatch } from 'firebase/firestore';

let env;
const future = Timestamp.fromDate(new Date(Date.now() + 60 * 60 * 1000));
const start = Timestamp.fromDate(new Date(Date.now() + 30 * 60 * 1000));

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-lastbite',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'), host: '127.0.0.1', port: 8080 },
  });
});

after(async () => { if (env) await env.cleanup(); });
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    for (const [uid, role, approved] of [
      ['shop1', 'shop', false], ['shop2', 'shop', false],
      ['customer1', 'customer', false], ['customer2', 'customer', false],
      ['charity1', 'charity', true], ['charity2', 'charity', false],
      ['admin1', 'admin', false],
    ]) {
      await setDoc(doc(db, 'users', uid), { uid, displayName: uid, role, charityApproved: approved, favouriteShopIds: [], city: 'Lahore', createdAt: Timestamp.now() });
    }
    await setDoc(doc(db, 'shops', 'shop1'), { ownerUid: 'shop1', name: 'Bakery', address: 'Main Road', openingHours: '8-8', city: 'Lahore', lat: 31.5, lng: 74.3, createdAt: Timestamp.now() });
    await setDoc(doc(db, 'bags', 'bag1'), { shopId: 'shop1', category: 'bakery', originalPricePkr: 500, pricePkr: 250, quantity: 2, pickupStart: start, pickupEnd: future, closed: false, createdAt: Timestamp.now() });
    await setDoc(doc(db, 'slots', 'paid1'), slot('paid'));
    await setDoc(doc(db, 'slots', 'free1'), slot('free'));
  });
});

function slot(mode) {
  return { bagId: 'bag1', shopId: 'shop1', mode, status: 'available', claimantUid: null, pickupToken: null, claimedAt: null, collectedAt: null };
}
function db(uid) { return env.authenticatedContext(uid).firestore(); }
function claimData(uid) { return { status: 'reserved', claimantUid: uid, pickupToken: '0123456789abcdef0123456789abcdef', claimedAt: serverTimestamp() }; }
function ids(snap) { return snap.docs.map((d) => d.id).sort(); }

test('only a shop can create its offer', async () => {
  const offer = { shopId: 'customer1', category: 'bakery', originalPricePkr: 500, pricePkr: 250, quantity: 1, pickupStart: start, pickupEnd: future, closed: false, createdAt: serverTimestamp() };
  await assertFails(setDoc(doc(db('customer1'), 'bags', 'forged'), offer));
});

test('shop cannot create a new offer without its image in the batch', async () => {
  const offer = { shopId: 'shop1', category: 'bakery', originalPricePkr: 500,
    pricePkr: 250, quantity: 1, pickupStart: start, pickupEnd: future,
    closed: false, createdAt: serverTimestamp() };
  await assertFails(setDoc(doc(db('shop1'), 'bags', 'no-photo'), offer));
});

test('customer can claim paid stock but charity cannot', async () => {
  await assertFails(updateDoc(doc(db('charity1'), 'slots', 'paid1'), claimData('charity1')));
  await assertSucceeds(updateDoc(doc(db('customer1'), 'slots', 'paid1'), claimData('customer1')));
  await assertFails(getDoc(doc(db('customer2'), 'slots', 'paid1')));
});

test('only an approved charity can claim free stock', async () => {
  await assertFails(updateDoc(doc(db('charity2'), 'slots', 'free1'), claimData('charity2')));
  await assertSucceeds(updateDoc(doc(db('charity1'), 'slots', 'free1'), claimData('charity1')));
});

test('donation converts only available paid stock', async () => {
  await assertFails(updateDoc(doc(db('customer1'), 'slots', 'paid1'), { mode: 'free' }));
  await assertSucceeds(updateDoc(doc(db('shop1'), 'slots', 'paid1'), { mode: 'free' }));
  await assertFails(updateDoc(doc(db('shop1'), 'slots', 'free1'), { mode: 'paid' }));
});

test('only owning shop can confirm pickup and it is one-time', async () => {
  await updateDoc(doc(db('customer1'), 'slots', 'paid1'), claimData('customer1'));
  await assertFails(updateDoc(doc(db('shop2'), 'slots', 'paid1'), { status: 'collected', collectedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(doc(db('shop1'), 'slots', 'paid1'), { status: 'collected', collectedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(db('shop1'), 'slots', 'paid1'), { status: 'collected', collectedAt: serverTimestamp() }));
});

test('two customers cannot claim the same final slot', async () => {
  async function take(uid) {
    const client = db(uid);
    return runTransaction(client, async (tx) => {
      const ref = doc(client, 'slots', 'paid1');
      const current = await tx.get(ref);
      if (current.data().status !== 'available') throw new Error('taken');
      tx.update(ref, claimData(uid));
    });
  }
  const results = await Promise.allSettled([take('customer1'), take('customer2')]);
  assert.equal(results.filter((result) => result.status === 'fulfilled').length, 1);
});

test('shop can create the maximum 50 slots with its offer in one batch', async () => {
  const client = db('shop1');
  const batch = writeBatch(client);
  batch.set(doc(client, 'bags', 'large'), {
    shopId: 'shop1', category: 'bakery', originalPricePkr: 500, pricePkr: 250,
    quantity: 50, pickupStart: start, pickupEnd: future, closed: false,
    createdAt: serverTimestamp(),
  });
  batch.set(doc(client, 'bagImages', 'large'), {
    bagId: 'large', shopId: 'shop1', mimeType: 'image/jpeg',
    bytes: Bytes.fromUint8Array(new Uint8Array([255, 216, 255])),
    createdAt: serverTimestamp(),
  });
  for (let i = 0; i < 50; i++) batch.set(doc(client, 'slots', `large-${i}`), {
    bagId: 'large', shopId: 'shop1', mode: 'paid', status: 'available',
    claimantUid: null, pickupToken: null, claimedAt: null, collectedAt: null,
  });
  await assertSucceeds(batch.commit());
});

test('only the owning shop can attach a small JPEG image to a bag', async () => {
  const image = { bagId: 'bag1', shopId: 'shop1', mimeType: 'image/jpeg', bytes: Bytes.fromUint8Array(new Uint8Array([255, 216, 255])), createdAt: serverTimestamp() };
  await assertFails(setDoc(doc(db('customer1'), 'bagImages', 'bag1'), image));
  await assertSucceeds(setDoc(doc(db('shop1'), 'bagImages', 'bag1'), image));
  await assertSucceeds(getDoc(doc(db('customer1'), 'bagImages', 'bag1')));
  await assertFails(updateDoc(doc(db('shop1'), 'bagImages', 'bag1'), { mimeType: 'image/png' }));
});

test('signed-in customer and charity can query available slots only', async () => {
  const anon = env.unauthenticatedContext().firestore();
  await assertFails(getDocs(query(collection(anon, 'slots'), where('status', '==', 'available'))));

  const customerAll = await assertSucceeds(getDocs(query(collection(db('customer1'), 'slots'), where('status', '==', 'available'))));
  assert.deepEqual(ids(customerAll), ['free1', 'paid1']);

  const customerBag = await assertSucceeds(getDocs(query(
    collection(db('customer1'), 'slots'),
    where('bagId', '==', 'bag1'),
    where('mode', '==', 'paid'),
    where('status', '==', 'available'),
  )));
  assert.deepEqual(ids(customerBag), ['paid1']);

  const charityBag = await assertSucceeds(getDocs(query(
    collection(db('charity1'), 'slots'),
    where('bagId', '==', 'bag1'),
    where('mode', '==', 'free'),
    where('status', '==', 'available'),
  )));
  assert.deepEqual(ids(charityBag), ['free1']);

  await updateDoc(doc(db('customer1'), 'slots', 'paid1'), claimData('customer1'));
  const remaining = await assertSucceeds(getDocs(query(collection(db('charity1'), 'slots'), where('status', '==', 'available'))));
  assert.deepEqual(ids(remaining), ['free1']);
  await assertFails(getDocs(collection(db('customer2'), 'slots')));
});

test('customer and charity can query own pickup history while other users cannot read reserved private slots', async () => {
  await updateDoc(doc(db('customer1'), 'slots', 'paid1'), claimData('customer1'));
  await updateDoc(doc(db('charity1'), 'slots', 'free1'), claimData('charity1'));

  const customerHistory = await assertSucceeds(getDocs(query(
    collection(db('customer1'), 'slots'),
    where('claimantUid', '==', 'customer1'),
  )));
  assert.deepEqual(ids(customerHistory), ['paid1']);

  const charityHistory = await assertSucceeds(getDocs(query(
    collection(db('charity1'), 'slots'),
    where('claimantUid', '==', 'charity1'),
  )));
  assert.deepEqual(ids(charityHistory), ['free1']);

  await assertFails(getDoc(doc(db('customer2'), 'slots', 'paid1')));
  await assertFails(getDoc(doc(db('charity1'), 'slots', 'paid1')));
  await assertFails(getDoc(doc(db('shop2'), 'slots', 'paid1')));
  await assertFails(getDocs(query(collection(db('customer2'), 'slots'), where('claimantUid', '==', 'customer1'))));
  await assertFails(getDocs(query(collection(db('customer2'), 'slots'), where('status', '==', 'reserved'))));

  await updateDoc(doc(db('shop1'), 'slots', 'paid1'), { status: 'collected', collectedAt: serverTimestamp() });
  const afterPickup = await assertSucceeds(getDocs(query(
    collection(db('customer1'), 'slots'),
    where('claimantUid', '==', 'customer1'),
  )));
  assert.equal(afterPickup.docs[0].data().status, 'collected');
});

test('owning shop can query all its slots by shopId while other users cannot', async () => {
  await updateDoc(doc(db('customer1'), 'slots', 'paid1'), claimData('customer1'));

  const shopSlots = await assertSucceeds(getDocs(query(
    collection(db('shop1'), 'slots'),
    where('shopId', '==', 'shop1'),
  )));
  assert.deepEqual(ids(shopSlots), ['free1', 'paid1']);

  await assertFails(getDocs(query(collection(db('shop2'), 'slots'), where('shopId', '==', 'shop1'))));
  await assertFails(getDocs(query(collection(db('customer1'), 'slots'), where('shopId', '==', 'shop1'))));
});

test('owning shop can query its collected dashboard slots by shopId and status collected', async () => {
  await updateDoc(doc(db('customer1'), 'slots', 'paid1'), claimData('customer1'));
  await updateDoc(doc(db('charity1'), 'slots', 'free1'), claimData('charity1'));
  await updateDoc(doc(db('shop1'), 'slots', 'paid1'), { status: 'collected', collectedAt: serverTimestamp() });

  const collected = await assertSucceeds(getDocs(query(
    collection(db('shop1'), 'slots'),
    where('shopId', '==', 'shop1'),
    where('status', '==', 'collected'),
  )));
  assert.deepEqual(ids(collected), ['paid1']);

  await assertFails(getDocs(query(
    collection(db('shop2'), 'slots'),
    where('shopId', '==', 'shop1'),
    where('status', '==', 'collected'),
  )));
  await assertFails(getDocs(query(
    collection(db('shop1'), 'slots'),
    where('status', '==', 'collected'),
  )));
});

test('charity uploads verification doc; only charity and admin can read; only admin approves', async () => {
  const docPayload = {
    uid: 'charity2',
    documentTitle: 'NGO Registration',
    mimeType: 'image/jpeg',
    bytes: Bytes.fromUint8Array(new Uint8Array([255, 216, 255])),
    submittedAt: serverTimestamp(),
  };

  await assertFails(setDoc(doc(db('customer1'), 'charityDocuments', 'charity2'), docPayload));
  await assertSucceeds(setDoc(doc(db('charity2'), 'charityDocuments', 'charity2'), docPayload));
  await assertSucceeds(getDoc(doc(db('charity2'), 'charityDocuments', 'charity2')));
  await assertSucceeds(getDoc(doc(db('admin1'), 'charityDocuments', 'charity2')));
  await assertFails(getDoc(doc(db('customer1'), 'charityDocuments', 'charity2')));

  await assertFails(setDoc(doc(db('newadmin'), 'users', 'newadmin'), {
    uid: 'newadmin', displayName: 'Fake Admin', role: 'admin',
    charityApproved: false, favouriteShopIds: [], city: 'Lahore', createdAt: serverTimestamp(),
  }));

  await assertFails(updateDoc(doc(db('charity2'), 'users', 'charity2'), {
    charityApproved: true, charityReviewStatus: 'approved', charityReviewNote: 'self',
  }));
  await assertSucceeds(updateDoc(doc(db('admin1'), 'users', 'charity2'), {
    charityApproved: true, charityReviewStatus: 'approved', charityReviewNote: 'Verified cert',
  }));
  await assertSucceeds(updateDoc(doc(db('charity2'), 'slots', 'free1'), claimData('charity2')));
});

test('admin can disable shop; disabled shop cannot post or re-enable itself; claims blocked', async () => {
  await assertFails(updateDoc(doc(db('customer1'), 'shops', 'shop1'), { disabled: true }));
  await assertSucceeds(updateDoc(doc(db('admin1'), 'shops', 'shop1'), { disabled: true }));
  await assertFails(updateDoc(doc(db('shop1'), 'shops', 'shop1'), { disabled: false }));

  const client = db('shop1');
  const batch = writeBatch(client);
  batch.set(doc(client, 'bags', 'blocked-bag'), {
    shopId: 'shop1', category: 'bakery', originalPricePkr: 500, pricePkr: 250,
    quantity: 1, pickupStart: start, pickupEnd: future, closed: false,
    createdAt: serverTimestamp(),
  });
  batch.set(doc(client, 'bagImages', 'blocked-bag'), {
    bagId: 'blocked-bag', shopId: 'shop1', mimeType: 'image/jpeg',
    bytes: Bytes.fromUint8Array(new Uint8Array([255, 216, 255])),
    createdAt: serverTimestamp(),
  });
  await assertFails(batch.commit());

  await assertFails(updateDoc(doc(db('customer1'), 'slots', 'paid1'), claimData('customer1')));
  await assertSucceeds(updateDoc(doc(db('admin1'), 'shops', 'shop1'), { disabled: false }));
  await assertSucceeds(updateDoc(doc(db('customer1'), 'slots', 'paid1'), claimData('customer1')));
});

test('shop can post custom category with bag details; invalid values rejected; legacy user profile can update', async () => {
  const client = db('shop1');
  const validBatch = writeBatch(client);
  validBatch.set(doc(client, 'bags', 'custom-cat'), {
    shopId: 'shop1', category: 'Fast Food', details: '2 burgers and 1 brownie',
    originalPricePkr: 1000, pricePkr: 500, quantity: 2,
    pickupStart: start, pickupEnd: future, closed: false, createdAt: serverTimestamp(),
  });
  validBatch.set(doc(client, 'bagImages', 'custom-cat'), {
    bagId: 'custom-cat', shopId: 'shop1', mimeType: 'image/jpeg',
    bytes: Bytes.fromUint8Array(new Uint8Array([255, 216, 255])), createdAt: serverTimestamp(),
  });
  await assertSucceeds(validBatch.commit());

  const badBatch = writeBatch(client);
  badBatch.set(doc(client, 'bags', 'too-long'), {
    shopId: 'shop1', category: 'Meals', details: 'x'.repeat(301),
    originalPricePkr: 1000, pricePkr: 500, quantity: 1,
    pickupStart: start, pickupEnd: future, closed: false, createdAt: serverTimestamp(),
  });
  badBatch.set(doc(client, 'bagImages', 'too-long'), {
    bagId: 'too-long', shopId: 'shop1', mimeType: 'image/jpeg',
    bytes: Bytes.fromUint8Array(new Uint8Array([255, 216, 255])), createdAt: serverTimestamp(),
  });
  await assertFails(badBatch.commit());

  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'users', 'legacy1'), {
      uid: 'legacy1', displayName: 'Legacy', role: 'customer',
      charityApproved: false, city: 'Lahore', createdAt: Timestamp.now(),
    });
  });
  await assertSucceeds(updateDoc(doc(db('legacy1'), 'users', 'legacy1'), {
    displayName: 'Legacy Updated', city: 'Karachi',
  }));
});
