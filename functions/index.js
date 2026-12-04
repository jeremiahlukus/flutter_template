// Server-side work the client cannot be trusted to finish.
//
// Deploy with: firebase deploy --only functions
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getStorage } = require('firebase-admin/storage');
const functions = require('firebase-functions/v1');

initializeApp();

/**
 * Removes everything a user owns when their account is deleted.
 *
 * "Delete account" in the app deletes the Firebase Auth user and nothing else.
 * The client cannot do the rest safely: `user.delete()` can fail with
 * `requires-recent-login` *after* the data is gone, and an app killed halfway
 * leaves the remainder for ever. This runs after the account is really gone,
 * with admin rights, and is retried by the platform if it throws.
 *
 * It mirrors the path scheme in `firestore.rules` and `storage.rules`:
 * everything a user owns lives under `users/{uid}`. A feature that stores user
 * data anywhere else must add its path here, or that data outlives the account.
 *
 * A first-generation function on purpose: second-generation functions have no
 * "auth user deleted" trigger.
 */
exports.deleteUserData = functions.auth.user().onDelete(async (user) => {
  const uid = user.uid;

  // The document and every subcollection beneath it — notes, devices, and
  // whatever a fork adds later.
  await getFirestore().recursiveDelete(getFirestore().doc(`users/${uid}`));

  // The trailing slash matters: without it, deleting `users/ab` would also
  // delete `users/abc`.
  await getStorage().bucket().deleteFiles({ prefix: `users/${uid}/` });

  functions.logger.info('Deleted user data', { uid });
});
