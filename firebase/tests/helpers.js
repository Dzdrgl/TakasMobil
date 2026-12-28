import { readFileSync } from 'node:fs';
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { doc, setDoc } from 'firebase/firestore';

export const createEnvironment = () =>
  initializeTestEnvironment({
    projectId: 'demo-takasmobil',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') },
    storage: { rules: readFileSync('storage.rules', 'utf8') },
  });

export const listing = (postId, ownerId, extra = {}) => ({
  postId,
  ownerId,
  caption: postId,
  description: '',
  geoLocation: 'Sakarya',
  username: ownerId,
  profile: '',
  mediaUrl: '',
  date: 1,
  likes: {},
  likeCount: 0,
  ...extra,
});

const snapshot = (postId, ownerId) => ({ postId, ownerId, username: ownerId, caption: postId, mediaUrl: '' });

export const offer = (offeredId, fromUserId, requestedId, toUserId, extra = {}) => ({
  id: `${offeredId}_${requestedId}`,
  fromUserId,
  toUserId,
  offered: snapshot(offeredId, fromUserId),
  requested: snapshot(requestedId, toUserId),
  status: 'pending',
  createdAt: 1,
  ...extra,
});

export const listingPaths = (postId, ownerId) => [`posts/${ownerId}/posts/${postId}`, `allPosts/${postId}`];

/** Writes documents while bypassing the rules. */
export const seed = (env, documents) =>
  env.withSecurityRulesDisabled(async (context) => {
    for (const [path, data] of Object.entries(documents)) {
      await setDoc(doc(context.firestore(), path), data);
    }
  });

export const seedListing = (env, postId, ownerId, extra) =>
  seed(env, Object.fromEntries(
    [...listingPaths(postId, ownerId), `timeline/${ownerId}/timeline/${postId}`].map((path) => [path, listing(postId, ownerId, extra)]),
  ));
