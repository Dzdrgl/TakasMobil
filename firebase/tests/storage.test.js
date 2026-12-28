import { after, before, beforeEach, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { deleteObject, ref, uploadBytes } from 'firebase/storage';
import { createEnvironment } from './helpers.js';

let env;
const image = new Uint8Array([1, 2, 3]);
const upload = (userId, path, metadata) =>
  uploadBytes(ref(env.authenticatedContext(userId).storage(), path), image, { contentType: 'image/jpg', ...metadata });

before(async () => { env = await createEnvironment(); });
beforeEach(() => env.clearStorage());
after(() => env.cleanup());

test('users change only their own profile photo', async () => {
  await assertSucceeds(upload('ali', 'profile/ali'));
  await assertFails(upload('bora', 'profile/ali'));
});

test('only images are accepted', () =>
  assertFails(upload('ali', 'profile/ali', { contentType: 'text/html' })));

test('listing photos belong to their uploader', async () => {
  await assertFails(upload('bora', 'posts/a1', { customMetadata: { ownerId: 'ali' } }));
  await assertSucceeds(upload('ali', 'posts/a1', { customMetadata: { ownerId: 'ali' } }));
  await assertFails(upload('bora', 'posts/a1', { customMetadata: { ownerId: 'bora' } }));
  await assertFails(deleteObject(ref(env.authenticatedContext('bora').storage(), 'posts/a1')));
  await assertSucceeds(deleteObject(ref(env.authenticatedContext('ali').storage(), 'posts/a1')));
});
