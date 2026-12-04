# 0025 · App Check

- **Status:** Accepted
- **Created:** 2026-12-04

## Context

A Firebase project's API key and ids ship inside every build. They identify the
project; they do not protect it. Anyone who unpacks the app can sign up from a
script and call Firestore, Storage and Functions directly, never running the
client at all. The security rules still hold — that caller reaches only their
own `users/{uid}` — but every limit the *app* enforces is gone, and the bill is
the project owner's.

App Check closes that by attaching proof that a request comes from a genuine
build on a genuine device. The template had none.

The obvious approach — call `FirebaseAppCheck.instance.activate()` in
`bootstrap` — fails three ways. A simulator and a CI build can never pass real
attestation, so every developer is locked out the moment enforcement is turned
on. The emulators do not check it, so activation there is only a failing
network call on every launch. And an activation that throws would stop the app
starting over a feature whose whole enforcement is a console switch.

## Requirements

| ID | Requirement |
|---|---|
| 0025-R1 | App Check MUST be reached only through the `AppAttestation` interface and its provider. |
| 0025-R2 | A production build MUST attest with Play Integrity on Android, App Attest (falling back to DeviceCheck) on Apple platforms, and reCAPTCHA Enterprise on web. |
| 0025-R3 | A non-production build MUST use the debug provider on every platform. |
| 0025-R4 | A build pointed at the emulators MUST NOT activate App Check, whatever its environment. |
| 0025-R5 | A failed activation MUST NOT reach the caller; the app launches unattested. |
| 0025-R6 | A production web build with no site key MUST skip activation rather than activate with an empty key. |
| 0025-R7 | A recording implementation MUST exist for tests. |

## Non-goals

- **Turning enforcement on.** That is a per-product switch in the Firebase
  console, and flipping it before the apps are registered locks every user out.
  The template activates; each fork enforces. → task.md, Milestone 0.
- **The native capability.** App Attest needs the App Attest capability on the
  Xcode target, and Play Integrity needs the app's SHA-256 in the console. Both
  are per-app. → task.md, Milestone 0.
- **Verifying tokens in `functions/index.js`.** The one function is an auth
  trigger, which no client calls. A callable function added later should set
  `enforceAppCheck`.
- **Testing `bootstrap()` itself.** As in [0010](../0010-error-reporting/spec.md):
  it touches `Firebase.initializeApp` and `runApp`. That activation happens
  before the first frame is therefore asserted by reading, not by a test.
- **Replay protection** (limited-use tokens). Only meaningful for callable
  functions, of which there are none.

## Verification

| ID | Test |
|---|---|
| 0025-R1 | `test/architecture/architecture_test.dart` › `every Firebase singleton is reached only through a provider` |
| 0025-R2 | `test/core/app_check/app_attestation_test.dart` › `FirebaseAppAttestation` › `activates Play Integrity, App Attest and reCAPTCHA Enterprise in platform mode`; `…` › `attestationModeFor` › `uses platform attestation in production` |
| 0025-R3 | `…` › `FirebaseAppAttestation` › `activates the debug providers in debug mode`; `…` › `attestationModeFor` › `uses the debug provider outside production` |
| 0025-R4 | `…` › `attestationModeFor` › `is off whenever the build points at the emulators`; `…` › `does not touch App Check when off` |
| 0025-R5 | `…` › `FirebaseAppAttestation` › `never lets a failed activation reach the caller` |
| 0025-R6 | `…` › `FirebaseAppAttestation` › `skips a production web build that has no site key` |
| 0025-R7 | `…` › `RecordingAppAttestation` › `counts activations instead of performing them` |

## Open questions

- Nothing here has run against a real Firebase project: no token has been
  minted and enforcement has never been switched on. The first fork to do so
  should record what it found.
- Staging uses the debug provider, so a staging build distributed to testers
  needs each device's debug token registered. A fork with a real tester
  population may want staging on platform attestation instead.
