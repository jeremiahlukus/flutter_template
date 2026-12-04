# 0025 · App Check — plan

## 2026-12-04

**Shape.** One file, `lib/src/core/app_check/app_attestation.dart`: the
`AppAttestation` interface, `FirebaseAppAttestation`, a recording fake, and the
two providers. It follows `ErrorReporter` in [0010](../0010-error-reporting/spec.md)
deliberately — same reason for the seam, same "swallow your own failure" rule.

**The mode is a pure function of `AppConfig`.** `attestationModeFor` returns
`off`, `debug` or `platform`, so the matrix is testable without a Firebase
object and the implementation has one branch per mode rather than per
environment. Emulators are checked first: `USE_EMULATORS` already cannot be
true in production (0016-R7), so this cannot switch attestation off in a
release build.

**Fail open.** Activation is wrapped whole. Whether an unattested request is
refused is decided in the console; the client must not pre-empt that by failing
to start. This is the "fail open on ambiguity" rule from
[0021](../0021-app-updates/spec.md) applied to startup.

**Web key by `--dart-define`.** `APP_CHECK_WEB_KEY` is per-project and public,
so it is a build input, read once as `AppConfig.appCheckWebSiteKey`. Missing in
production, web skips activation: an empty key fails every token request, which
under enforcement is an outage, while unattested is recoverable.

**Where it runs.** `bootstrap`, after the error handlers and before `runApp`,
because the first frame is what starts reading Firestore.

**Considered and not done.** Putting the mode on `AppConfig` as a field: it is
derived from two fields already there, and a third that could disagree with
them is a bug waiting. Using the debug provider only in `kDebugMode`: a
release-mode staging build would then demand real attestation with no store
listing to attest against.
