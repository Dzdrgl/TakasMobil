import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import {
  Bytes, collection, deleteDoc, deleteField, doc, getDoc, getDocs, increment, query, runTransaction, setDoc, updateDoc, where, writeBatch,
} from 'firebase/firestore';
import { createEnvironment, listing, listingPaths, offer, seed, seedListing } from './helpers.js';

let env;
const as = (userId) => env.authenticatedContext(userId).firestore();
const guest = () => env.unauthenticatedContext().firestore();

before(async () => { env = await createEnvironment(); });
beforeEach(() => env.clearFirestore());
after(() => env.cleanup());

describe('profiles', () => {
  const profile = { uid: 'ali', username: 'ali', country: 'Sakarya', profileImageUrl: '' };

  test('guests cannot read profiles', async () => {
    await seed(env, { 'users/ali': profile });
    await assertFails(getDoc(doc(guest(), 'users/ali')));
    await assertSucceeds(getDoc(doc(as('bora'), 'users/ali')));
  });

  test('only the owner can write a profile', async () => {
    await assertSucceeds(setDoc(doc(as('ali'), 'users/ali'), profile));
    await assertFails(updateDoc(doc(as('bora'), 'users/ali'), { username: 'x' }));
  });

  test('the verified badge needs a confirmed email', async () => {
    await seed(env, { 'users/ali': profile });
    const verified = env.authenticatedContext('ali', { email_verified: true }).firestore();
    await assertFails(updateDoc(doc(as('ali'), 'users/ali'), { emailVerified: true }));
    await assertSucceeds(updateDoc(doc(verified, 'users/ali'), { emailVerified: true }));
  });

  test('a profile cannot contain an email, and an old one can be removed', async () => {
    await assertFails(setDoc(doc(as('ali'), 'users/ali'), { ...profile, email: 'a@b.c' }));
    await seed(env, { 'users/ali': { ...profile, email: 'a@b.c' } });
    await assertSucceeds(updateDoc(doc(as('ali'), 'users/ali'), { email: deleteField() }));
  });
});

describe('listings', () => {
  const like = (db, postId, ownerId, userId, liked, amount = liked ? 1 : -1) => {
    const batch = writeBatch(db);
    for (const path of listingPaths(postId, ownerId)) {
      batch.update(doc(db, path), { [`likes.${userId}`]: liked, likeCount: increment(amount) });
    }
    return batch.commit();
  };

  test('users publish only under their own name', async () => {
    for (const path of [...listingPaths('a1', 'ali'), 'timeline/ali/timeline/a1']) {
      await assertFails(setDoc(doc(as('bora'), path), listing('a1', 'ali')));
      await assertSucceeds(setDoc(doc(as('ali'), path), listing('a1', 'ali')));
    }
  });

  test('a new listing cannot start with likes or as traded', async () => {
    await assertFails(setDoc(doc(as('ali'), 'allPosts/a1'), listing('a1', 'ali', { likeCount: 50 })));
    await assertFails(setDoc(doc(as('ali'), 'allPosts/a1'), listing('a1', 'ali', { isTraded: true })));
  });

  test('users can like and unlike once', async () => {
    await seedListing(env, 'a1', 'ali');
    await assertSucceeds(like(as('bora'), 'a1', 'ali', 'bora', true));
    await assertFails(like(as('bora'), 'a1', 'ali', 'bora', true));
    await assertSucceeds(like(as('bora'), 'a1', 'ali', 'bora', false));
  });

  test('users cannot fake likes', async () => {
    await seedListing(env, 'a1', 'ali');
    await assertFails(like(as('bora'), 'a1', 'ali', 'can', true));
    await assertFails(like(as('bora'), 'a1', 'ali', 'bora', true, 10));
    await assertFails(updateDoc(doc(as('ali'), 'allPosts/a1'), { likeCount: 99 }));
  });

  test('users cannot like their own listing', async () => {
    await seedListing(env, 'a1', 'ali');
    await assertFails(like(as('ali'), 'a1', 'ali', 'ali', true));
  });

  test('only the owner can edit a listing, and only until it is traded', async () => {
    const paths = [...listingPaths('a1', 'ali'), 'timeline/ali/timeline/a1'];
    const changes = { caption: 'new', description: 'd', category: 'books', wantedCategories: ['toys'], mediaUrl: 'x', mediaUrls: ['x', 'y'] };
    await seedListing(env, 'a1', 'ali');
    for (const path of paths) {
      await assertSucceeds(updateDoc(doc(as('ali'), path), changes));
      await assertFails(updateDoc(doc(as('bora'), path), { caption: 'x' }));
      await assertFails(updateDoc(doc(as('ali'), path), { caption: '' }));
      await assertFails(updateDoc(doc(as('ali'), path), { ownerId: 'bora' }));
      await assertFails(updateDoc(doc(as('ali'), path), { likeCount: 9 }));
    }
    await seedListing(env, 'a1', 'ali', { isTraded: true });
    for (const path of paths) await assertFails(updateDoc(doc(as('ali'), path), { caption: 'x' }));
  });

  test('nobody can mark a listing as traded without an offer', async () => {
    await seedListing(env, 'a1', 'ali');
    await assertFails(updateDoc(doc(as('bora'), 'allPosts/a1'), { isTraded: true }));
    await assertFails(updateDoc(doc(as('ali'), 'allPosts/a1'), { isTraded: true, tradeOfferId: 'missing' }));
  });

  test('only the owner can delete', async () => {
    await seedListing(env, 'a1', 'ali');
    await assertFails(deleteDoc(doc(as('bora'), 'allPosts/a1')));
    const db = as('ali');
    const batch = writeBatch(db);
    [...listingPaths('a1', 'ali'), 'timeline/ali/timeline/a1'].forEach((path) => batch.delete(doc(db, path)));
    await assertSucceeds(batch.commit());
  });
});

describe('photos', () => {
  const photo = (ownerId, size = 3) => ({ ownerId, data: Bytes.fromUint8Array(new Uint8Array(size)) });

  test('a listing and its photo are published together', async () => {
    const db = as('ali');
    const batch = writeBatch(db);
    batch.set(doc(db, 'images/p1'), photo('ali'));
    [...listingPaths('a1', 'ali'), 'timeline/ali/timeline/a1']
      .forEach((path) => batch.set(doc(db, path), listing('a1', 'ali', { mediaUrl: 'p1' })));
    await assertSucceeds(batch.commit());
    await assertSucceeds(getDoc(doc(as('bora'), 'images/p1')));
    await assertFails(getDoc(doc(guest(), 'images/p1')));
  });

  test('photos must be small, binary and owned by the uploader', async () => {
    await assertFails(setDoc(doc(as('bora'), 'images/p1'), photo('ali')));
    await assertFails(setDoc(doc(as('ali'), 'images/p1'), photo('ali', 300001)));
    await assertFails(setDoc(doc(as('ali'), 'images/p1'), { ownerId: 'ali', data: 'text' }));
  });

  test('photos cannot be replaced, and only the owner can delete them', async () => {
    await assertSucceeds(setDoc(doc(as('ali'), 'images/p1'), photo('ali')));
    await assertFails(setDoc(doc(as('bora'), 'images/p1'), photo('bora')));
    await assertFails(deleteDoc(doc(as('bora'), 'images/p1')));
    await assertSucceeds(deleteDoc(doc(as('ali'), 'images/p1')));
  });
});

describe('swap offers', () => {
  const id = 'a1_b1';
  const send = (db, data = offer('a1', 'ali', 'b1', 'bora')) =>
    runTransaction(db, async (transaction) => {
      const ref = doc(db, `tradeOffers/${data.id}`);
      await transaction.get(ref);
      transaction.set(ref, data);
    });
  const answer = (db, status, offerId = id) => updateDoc(doc(db, `tradeOffers/${offerId}`), { status });
  const accept = (db, posts = [['a1', 'ali'], ['b1', 'bora']], offerId = id) => {
    const batch = writeBatch(db);
    batch.update(doc(db, `tradeOffers/${offerId}`), { status: 'accepted' });
    posts.flatMap(([postId, ownerId]) => listingPaths(postId, ownerId))
      .forEach((path) => batch.update(doc(db, path), { isTraded: true, tradeOfferId: offerId }));
    return batch.commit();
  };

  beforeEach(async () => {
    await seedListing(env, 'a1', 'ali');
    await seedListing(env, 'b1', 'bora');
    await seedListing(env, 'c1', 'can');
  });

  test('a user can offer their own listing', () => assertSucceeds(send(as('ali'))));

  test('invalid offers are refused', async () => {
    await assertFails(send(as('can')));
    await assertFails(send(as('ali'), offer('c1', 'ali', 'b1', 'bora')));
    await assertFails(send(as('ali'), offer('a1', 'ali', 'b1', 'bora', { status: 'accepted' })));
    await assertFails(send(as('ali'), offer('a1', 'ali', 'missing', 'bora')));
  });

  test('only participants can read an offer', async () => {
    await seed(env, { [`tradeOffers/${id}`]: offer('a1', 'ali', 'b1', 'bora') });
    await assertSucceeds(getDoc(doc(as('bora'), `tradeOffers/${id}`)));
    await assertFails(getDoc(doc(as('can'), `tradeOffers/${id}`)));
    await assertSucceeds(getDocs(query(collection(as('bora'), 'tradeOffers'), where('toUserId', '==', 'bora'))));
    await assertFails(getDocs(collection(as('bora'), 'tradeOffers')));
  });

  test('the receiver rejects and the sender cancels, not the other way around', async () => {
    await seed(env, { [`tradeOffers/${id}`]: offer('a1', 'ali', 'b1', 'bora') });
    await assertFails(answer(as('ali'), 'rejected'));
    await assertFails(answer(as('bora'), 'cancelled'));
    await assertFails(answer(as('can'), 'rejected'));
    await assertSucceeds(answer(as('bora'), 'rejected'));
    await assertFails(answer(as('ali'), 'cancelled'));
  });

  test('a closed offer can be sent again by its sender', async () => {
    await seed(env, { [`tradeOffers/${id}`]: offer('a1', 'ali', 'b1', 'bora', { status: 'cancelled' }) });
    await assertFails(answer(as('bora'), 'pending'));
    await assertSucceeds(send(as('ali')));
  });

  test('only the receiver can accept, together with both listings', async () => {
    await seed(env, { [`tradeOffers/${id}`]: offer('a1', 'ali', 'b1', 'bora') });
    await assertFails(accept(as('ali')));
    await assertFails(answer(as('bora'), 'accepted'));
    await assertFails(accept(as('bora'), [['b1', 'bora']]));
    await assertFails(accept(as('bora'), [['a1', 'ali'], ['b1', 'bora'], ['c1', 'can']]));
    await assertSucceeds(accept(as('bora')));
  });

  test('a listing cannot be traded twice', async () => {
    await seed(env, {
      [`tradeOffers/${id}`]: offer('a1', 'ali', 'b1', 'bora'),
      'tradeOffers/c1_b1': offer('c1', 'can', 'b1', 'bora'),
    });
    await assertSucceeds(accept(as('bora')));
    await assertFails(accept(as('bora'), [['c1', 'can'], ['b1', 'bora']], 'c1_b1'));
    await assertFails(send(as('can'), offer('c1', 'can', 'a1', 'ali')));
  });
});

describe('chat', () => {
  const path = 'chats/ali/chats/bora/conversation/m1';
  const message = { senderId: 'ali', recipientId: 'bora', textMessage: 'selam' };

  test('only the two people can read a conversation', async () => {
    await seed(env, { [path]: message });
    for (const userId of ['ali', 'bora']) {
      await assertSucceeds(getDocs(collection(as(userId), 'chats/ali/chats/bora/conversation')));
    }
    await assertFails(getDocs(collection(as('can'), 'chats/ali/chats/bora/conversation')));
  });

  test('messages cannot be sent as someone else', async () => {
    await assertFails(setDoc(doc(as('bora'), path), message));
    await assertSucceeds(setDoc(doc(as('ali'), path), message));
  });

  test('a sender updates both inboxes but reads only their own', async () => {
    await assertSucceeds(setDoc(doc(as('ali'), 'messages/ali/messages/bora'), { userId: 'bora' }));
    await assertSucceeds(setDoc(doc(as('ali'), 'messages/bora/messages/ali'), { userId: 'ali' }));
    await assertFails(setDoc(doc(as('can'), 'messages/bora/messages/ali'), { userId: 'ali' }));
    await assertFails(getDocs(collection(as('ali'), 'messages/bora/messages')));
  });
});

describe('safety', () => {
  const block = (ownerId, userId) => seed(env, { [`blocks/${ownerId}/blocked/${userId}`]: { createdAt: 1 } });

  test('a block list is private to its owner', async () => {
    await assertSucceeds(setDoc(doc(as('bora'), 'blocks/bora/blocked/ali'), { createdAt: 1 }));
    await assertFails(setDoc(doc(as('ali'), 'blocks/bora/blocked/can'), { createdAt: 1 }));
    await assertFails(setDoc(doc(as('bora'), 'blocks/bora/blocked/bora'), { createdAt: 1 }));
    await assertFails(getDocs(collection(as('ali'), 'blocks/bora/blocked')));
    await assertFails(deleteDoc(doc(as('ali'), 'blocks/bora/blocked/ali')));
    await assertSucceeds(deleteDoc(doc(as('bora'), 'blocks/bora/blocked/ali')));
  });

  test('blocked users cannot message each other', async () => {
    const send = (from, to) => {
      const db = as(from);
      const batch = writeBatch(db);
      batch.set(doc(db, `chats/${from}/chats/${to}/conversation/m1`), { senderId: from, recipientId: to });
      batch.set(doc(db, `messages/${from}/messages/${to}`), { userId: to });
      batch.set(doc(db, `messages/${to}/messages/${from}`), { userId: from });
      return batch.commit();
    };
    await assertSucceeds(send('ali', 'bora'));
    await block('bora', 'ali');
    await assertFails(send('ali', 'bora'));
    await assertFails(send('bora', 'ali'));
    await assertFails(setDoc(doc(as('ali'), 'messages/bora/messages/ali'), { userId: 'ali' }));
    await assertSucceeds(send('can', 'bora'));
  });

  test('a blocked user cannot send an offer', async () => {
    await seedListing(env, 'a1', 'ali');
    await seedListing(env, 'b1', 'bora');
    await block('bora', 'ali');
    await assertFails(setDoc(doc(as('ali'), 'tradeOffers/a1_b1'), offer('a1', 'ali', 'b1', 'bora')));
  });

  test('reports are write-only and carry the real reporter', async () => {
    const report = { reporterId: 'ali', reportedUserId: 'bora', postId: 'b1', reason: 'spam', createdAt: 1 };
    await assertSucceeds(setDoc(doc(as('ali'), 'reports/ali_b1'), report));
    await assertSucceeds(setDoc(doc(as('ali'), 'reports/ali_bora'), { ...report, postId: '' }));
    await assertFails(setDoc(doc(as('can'), 'reports/ali_b1'), report));
    await assertFails(setDoc(doc(as('ali'), 'reports/random'), report));
    await assertFails(setDoc(doc(as('ali'), 'reports/ali_b1'), { ...report, reason: 'x' }));
    await assertFails(getDoc(doc(as('ali'), 'reports/ali_b1')));
  });
});

describe('account deletion', () => {
  test('users can delete their own profile and messages, but not those of others', async () => {
    await seed(env, {
      'users/ali': { uid: 'ali' },
      'chats/ali/chats/bora/conversation/m1': { senderId: 'ali', recipientId: 'bora' },
      'messages/ali/messages/bora': { userId: 'bora' },
      'messages/bora/messages/ali': { userId: 'ali' },
    });
    const paths = ['chats/ali/chats/bora/conversation/m1', 'messages/ali/messages/bora', 'messages/bora/messages/ali', 'users/ali'];
    for (const path of paths) await assertFails(deleteDoc(doc(as('can'), path)));
    await assertFails(deleteDoc(doc(as('bora'), 'users/ali')));
    await assertFails(deleteDoc(doc(as('bora'), paths[0])));
    for (const path of paths) await assertSucceeds(deleteDoc(doc(as('ali'), path)));
  });
});
