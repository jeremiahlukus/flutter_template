# 0001 · Authentication

- **Status:** Accepted
- **Created:** 2026-08-21

## Context

Every app built from this template needs sign-in, and every one of them needs it
to be testable without a live Firebase project. Two things make that hard:

1. `FirebaseAuth.instance` is a global. Code that reaches for it directly cannot
   be tested at all.
2. `FirebaseAuth.authStateChanges()` is a **broadcast** stream. A subscriber that
   arrives after the SDK has settled receives nothing until the *next*
   transition — so an app that only listens can sit in its loading state
   indefinitely on a warm start.

Point 2 is not hypothetical: it is exactly the failure `firebase_auth_mocks`
reproduces, because it emits its initial event from its constructor.

## Requirements

| ID | Requirement |
|---|---|
| 0001-R1 | Nothing outside `firebase_providers.dart` MAY reference a Firebase SDK singleton directly. |
| 0001-R2 | The auth stream MUST emit the current state to every new subscriber, without waiting for a transition. |
| 0001-R3 | The auth stream MUST NOT emit consecutive duplicates. |
| 0001-R4 | A subscription to the auth stream MUST be cancellable, promptly and without deadlock. |
| 0001-R5 | The UI MUST see the app's own `AppUser`, never Firebase's `User`. |
| 0001-R6 | Every Firebase auth error MUST surface as an `AuthFailure` carrying a sentence fit to show a user. |
| 0001-R7 | Equivalent failures MUST produce identical copy — notably `wrong-password` and `invalid-credential`. |
| 0001-R8 | An operation requiring a signed-in user MUST fail with `no-current-user` rather than a null dereference. |
| 0001-R9 | Sign-in, sign-up, and sign-out MUST set or clear the analytics user id. |
| 0001-R10 | Form controllers MUST report failure by state, not by throwing, so screens need no try/catch. |
| 0001-R11 | Deleting an account MUST delete everything under `users/{uid}` in Firestore and in Storage, server-side. |
| 0001-R12 | Deleting an account MUST NOT touch another user's data, including a user whose id begins with the deleted one's. |

## Non-goals

- **Social sign-in.** It needs per-app provider setup, and
  `firebase_ui_oauth_google` rides on the desktop web-auth plugins
  `firebase_ui_auth` already pulls in (`flutter_web_auth_2`,
  `desktop_webview_window`; before `firebase_ui_auth` 4, `desktop_webview_auth`,
  which had no Swift Package Manager support). Add it deliberately, per app.
- **Custom sign-in UI.** `firebase_ui_auth` handles validation, error copy, and
  the sign-up toggle. Rewriting that is the work a template should save you.
- **Multi-factor auth.**

## Verification

| ID | Test |
|---|---|
| 0001-R1 | `test/core/firebase_providers_test.dart` › `every Firebase seam is replaceable` |
| 0001-R2 | `test/features/auth/auth_repository_test.dart` › `authStateChanges` › `emits the user when signed in` |
| 0001-R3 | `test/features/auth/auth_repository_test.dart` › `authStateChanges` › `does not re-emit an unchanged user` |
| 0001-R4 | `test/features/auth/auth_repository_test.dart` › `authStateChanges` › `the subscription can be cancelled` |
| 0001-R5 | `test/features/auth/app_user_test.dart` › `fromFirebase` › `copies every field across` |
| 0001-R6 | `test/features/auth/auth_repository_test.dart` › `AuthFailure` › `maps a known Firebase code to friendly copy` |
| 0001-R7 | `test/features/auth/auth_repository_test.dart` › `AuthFailure` › `maps invalid-credential to the same copy as wrong-password` |
| 0001-R8 | `test/features/auth/auth_repository_test.dart` › `updateDisplayName` › `throws when signed out` |
| 0001-R9 | `test/features/auth/auth_repository_test.dart` › `signOut` › `clears the user and the analytics id` |
| 0001-R10 | `test/features/auth/auth_providers_test.dart` › `AuthController` › `signIn surfaces a failure as an error state` |
| 0001-R11 | `test_rules/delete_user_data.test.js` › `removes the documents and files the deleted user owned` |
| 0001-R12 | `test_rules/delete_user_data.test.js` › `leaves every other user untouched, even one whose id shares a prefix` |

### Why account deletion finishes on the server

R11 and R12 were added on 2026-12-04. "Delete account" used to remove the
Firebase Auth user and nothing else, leaving every note, device token and file
the user owned — which both app stores forbid, and which nobody would notice
from inside the app.

The client cannot do the rest. `user.delete()` can fail with
`requires-recent-login` *after* the data has been removed, and an app killed
halfway leaves the remainder for ever. So the work is a Cloud Function,
`deleteUserData` in `functions/index.js`, on the auth "user deleted" trigger:
it runs only once the account is really gone, with admin rights, and the
platform retries it. The test runs that function in the Functions emulator
against the Auth, Firestore and Storage emulators — it is not a mock of it.

It deletes by path prefix, `users/{uid}`, which is the same boundary the
security rules enforce. A feature that stores user data anywhere else must add
its path to the function. The local cache is cleared separately, by
[0002-R17](../0002-notes-sync/spec.md).

Deploying it needs the Blaze plan: `firebase deploy --only functions`.

## Open questions

- Should anonymous sign-in be surfaced in the UI? The repository supports it
  (`signInAnonymously`); no screen offers it.
