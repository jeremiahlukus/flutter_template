import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { deleteApp, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { paths, pngBytes, validDevice, validNote } from './helpers.js';

// Runs the real `functions/index.js` in the Functions emulator: an account is
// deleted through the Auth emulator, and the trigger has to clean up after it.
// The admin SDK finds every emulator through the environment variables
// `firebase emulators:exec` sets.
describe('deleting an account', () => {
  let app;
  let auth;
  let db;
  let bucket;

  beforeAll(() => {
    app = initializeApp(
      {
        projectId: 'flutter-template-local',
        storageBucket: 'flutter-template-local.appspot.com',
      },
      'delete-user-data-test',
    );
    auth = getAuth(app);
    db = getFirestore(app);
    bucket = getStorage(app).bucket();
  });

  afterAll(() => deleteApp(app));

  /** Polls until [check] returns true; the trigger runs asynchronously. */
  async function eventually(check, timeoutMs = 15_000) {
    const deadline = Date.now() + timeoutMs;
    while (Date.now() < deadline) {
      if (await check()) return true;
      await new Promise((resolve) => setTimeout(resolve, 250));
    }
    return false;
  }

  /** Gives [uid] a profile document, a note, a device, and two files. */
  async function seed(uid) {
    await db.doc(paths.user(uid)).set({ displayName: uid });
    await db.doc(paths.note(uid, 'n1')).set(validNote());
    await db.doc(paths.device(uid, 't1')).set(validDevice());
    await bucket.file(paths.avatar(uid)).save(pngBytes);
    await bucket.file(paths.attachment(uid, 'n1', 'a.png')).save(pngBytes);
  }

  async function remaining(uid) {
    const docs = await Promise.all([
      db.doc(paths.user(uid)).get(),
      db.doc(paths.note(uid, 'n1')).get(),
      db.doc(paths.device(uid, 't1')).get(),
    ]);
    const [files] = await bucket.getFiles({ prefix: `users/${uid}/` });
    return docs.filter((d) => d.exists).length + files.length;
  }

  it('removes the documents and files the deleted user owned', async () => {
    const { uid } = await auth.createUser({ email: 'gone@example.com' });
    await seed(uid);
    expect(await remaining(uid)).toBe(5);

    await auth.deleteUser(uid);

    expect(await eventually(async () => (await remaining(uid)) === 0)).toBe(
      true,
    );
  });

  it('leaves every other user untouched, even one whose id shares a prefix', async () => {
    const { uid } = await auth.createUser({ uid: 'ab', email: 'ab@example.com' });
    await auth.createUser({ uid: 'abc', email: 'abc@example.com' });
    await seed('ab');
    await seed('abc');

    await auth.deleteUser(uid);

    expect(await eventually(async () => (await remaining('ab')) === 0)).toBe(
      true,
    );
    expect(await remaining('abc')).toBe(5);
  });
});
