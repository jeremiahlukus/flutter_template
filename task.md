# task.md

Working checklist for this template. Specs live in [`specs/`](specs/); this file
tracks the *work*.

Adding or changing behaviour? Start with `/speckit-specify` rather than editing
this file first. It says whether the change amends an existing spec or needs a
new one, and how much of `/speckit-plan` → `/speckit-tasks` →
`/speckit-implement` it owes. Per-feature work lives in that spec's `tasks.md`
while it is in flight — a git-ignored scratch file, not a record.
This file is for template-level work that spans features — the milestones below —
and for recording anything left incomplete.

Legend: `[x]` done · `[ ]` open · `[~]` partially done, see note

---

## Milestone 0 — Make it yours

Everything here is per-app setup. Nothing below this milestone works until it is
done, because `lib/firebase_options.dart` deliberately throws.

- [ ] **Rename the package.** Use the tool; do not hand-roll a `sed`.
      ```sh
      dart run tool/rename_package.dart your_app   # --dry-run to preview
      ```
      A bare find-and-replace leaves the project **not analyzing** — around 65
      `directives_ordering` errors, because `package:flutter_template/...` and
      `package:your_app/...` sort differently, and import blocks that were
      alphabetised no longer are. The tool does the replace and then runs
      `dart fix --code=directives_ordering` and `dart format`, so you end on a
      clean `flutter analyze`.

      It deliberately leaves `AppDatabase.databaseName` alone — see the next
      item. That works via a `// keep-on-rename` marker comment; add it to any
      line of your own where the package name is data rather than a reference.
- [ ] **Set the on-disk database name.** `AppDatabase.databaseName` in
      `lib/src/database/app_database.dart`, plus the expectation pinning it in
      `test/database/app_database_test.dart`.
      - Greenfield? Set it to your app name and move on.
      - **Replacing an app that is already shipped? Set it to that app's existing
        database name, and carry its `schemaVersion` and migrations forward.** Get
        this wrong and the app opens a brand-new empty file beside the real one.
        Every user's data is still on disk with nothing referencing it, and
        *nothing throws* — it reaches you as "the update wiped my account".
- [ ] **Set the bundle id / application id.** `flutter create --org com.yourco
      --project-name your_app .` over the top, or edit
      `android/app/build.gradle.kts` and the Xcode target.
- [ ] **Set the app's *display* name.** Separate from both of the above, and the
      rename tool deliberately leaves it alone — it cannot guess that "Flutter
      Template" should become "Acme Notes" rather than `acme_notes`. Five places,
      all user-visible:
      | Where | Shows up |
      |---|---|
      | `appTitle` in **every** `lib/src/l10n/arb/*.arb` | The sign-in screen heading |
      | `CFBundleDisplayName` in `ios/Runner/Info.plist` | Under the iOS icon |
      | `android:label` in `android/app/src/main/AndroidManifest.xml` | Under the Android icon |
      | `PRODUCT_NAME` in `macos/Runner/Configs/AppInfo.xcconfig` | macOS app name and menu bar |
      | `web/index.html` + `web/manifest.json` | Browser tab and installed PWA |

      Miss these and the app introduces itself as "Flutter Template" on the
      sign-in screen and sits under the launcher as `flutter_template`. Found by
      actually running a fresh fork, not by reading the checklist.
- [ ] **Create the Firebase project** and enable Email/Password auth, Firestore,
      Cloud Storage, and Analytics.
- [ ] **Generate the real Firebase config.**
      ```sh
      dart pub global activate flutterfire_cli
      flutterfire configure
      ```
      This replaces the throwing placeholder in `lib/firebase_options.dart`.
      Until you do, the app still launches — it shows the setup screen instead
      ([spec 0015](specs/0015-first-run/spec.md)). Do **not** run
      `tool/stub_firebase_options.dart` locally; it is for CI.

      Afterwards, delete the test `the committed placeholder throws it` in
      `test/app/firebase_setup_screen_test.dart`. It asserts on the placeholder,
      which no longer exists once this file is real.
- [ ] **Enable Crashlytics** in the Firebase console (Crashlytics → Enable).
- [ ] **Deploy the security rules.** They are written but not deployed:
      ```sh
      firebase deploy --only firestore:rules,storage
      ```
- [ ] **Deploy the account-deletion function.** `functions/index.js` removes
      everything under `users/{uid}` when an account is deleted; until it is
      deployed, "Delete account" leaves that data behind. Needs the Blaze plan.
      ```sh
      cd functions && npm ci && cd .. && firebase deploy --only functions
      ```
      If you store user data outside `users/{uid}`, add the path to the function.
      → [0001-R11](specs/0001-authentication/spec.md)
- [ ] **Turn on App Check.** The app already activates it at startup; nothing
      is *enforced* until you do this, and enforcing before the apps are
      registered locks every user out. In order:
      1. Console → App Check → register each app: Play Integrity (add the
         release SHA-256), App Attest (and add the App Attest capability to the
         Xcode target), reCAPTCHA Enterprise for web.
      2. Web only: build with `--dart-define=APP_CHECK_WEB_KEY=<site key>`.
      3. Run a dev build, copy the debug token it logs, and add it under
         App Check → Manage debug tokens. Repeat per developer device and CI.
      4. Watch the App Check metrics until verified requests are ~100%, then
         press **Enforce** for Firestore, Storage and Authentication.
      → [spec 0025](specs/0025-add-app-check/spec.md)
- [ ] **Pick your environments.** `AppConfig.forEnvironment` has placeholder API
      URLs; set the real ones and decide whether each flavour gets its own
      Firebase project (recommended — run `flutterfire configure` per project).
      ```sh
      flutter run --dart-define=APP_ENV=staging
      ```
- [ ] **Set your brand colour.** `AppBrand.fallback` in
      `lib/src/app/theme/app_brand.dart`. Trim the presets you do not want.
- [ ] **Decide your locales.** Delete `app_es.arb` if you ship English only, or
      add more; `flutter pub get` regenerates.
- [ ] **Reword the onboarding and setup copy.** The strings in
      `lib/src/l10n/arb/` describe *this template*, not your app — onboarding,
      the sign-in subtitles and the Firebase setup screen are the visible ones,
      and they are the first thing a user reads. Grep every ARB for `note` and
      for the app name; the copy has been kept feature-neutral so a rename is
      the only edit needed, but that only holds until you add your own strings.
- [ ] **Confirm the gates pass**: `dart run tool/preflight.dart`
- [ ] Delete the `notes` feature once you have a real one, or keep it as a
      worked example. It is the reference implementation for
      [spec 0002](specs/0002-notes-sync/spec.md).
      [`docs/your-first-feature.md`](docs/your-first-feature.md) lists every
      place it is wired in, and the steps for adding your own.

---

## Milestone 1 — Foundations *(done)*

- [x] Firebase Core bootstrap with `FlutterError.onError` + zone guard
- [x] Riverpod 3 provider graph; every Firebase singleton behind a seam
      → [0001-R1](specs/0001-authentication/spec.md)
- [x] `go_router` with a pure, exhaustively-tested route guard
      → [spec 0004](specs/0004-routing/spec.md)
- [x] Material 3 theming from a single seed colour, light + dark
- [x] `very_good_analysis` with every relaxation justified in
      `analysis_options.yaml`
- [x] Structured logging (`AppLogger`), quiet in release, swappable in tests

## Milestone 2 — Authentication *(done)*

- [x] `firebase_ui_auth` sign-in / sign-up / password reset
- [x] `AuthRepository` mapping every Firebase code to user-fit copy
      → [0001-R6](specs/0001-authentication/spec.md)
- [x] `AppUser` domain model with `label` / `initials` fallbacks
- [x] Auth stream seeds its current value and is cancellable
      → [0001-R2, 0001-R4](specs/0001-authentication/spec.md)
- [x] Profile: rename, avatar upload, sign out, delete account
- [x] Email-verification warning surfaced in the UI

## Milestone 3 — Data *(done)*

- [x] Drift schema, in-memory factory, UTC-safe datetimes
      → [spec 0003](specs/0003-local-persistence/spec.md)
- [x] Offline-first notes: push-before-pull, pending-write preservation
      → [spec 0002](specs/0002-notes-sync/spec.md)
- [x] Firestore scoped to `users/{uid}/notes`
- [x] Cloud Storage repository + in-memory double
      → [spec 0006](specs/0006-file-storage/spec.md)
- [x] Settings persisted in Drift, driving the live theme

## Milestone 4 — Quality *(done)*

- [x] 1067 Dart tests + 52 emulator tests + 12 goldens; **95.1%** line coverage against an 85% floor
- [x] `tool/check_coverage.dart` — zero-dependency gate, justified exclusions
      → [spec 0007](specs/0007-quality-gates/spec.md)
- [x] CI: lockfile → format → codegen freshness → translations → web compatibility →
      Verification tables → analyze → test → coverage → build matrix
- [x] `dart run tool/preflight.dart` — the same checks in the same order, locally,
      in one command; a test reads `ci.yaml` and fails if the two drift apart
      → [0007-R17](specs/0007-quality-gates/spec.md)
- [x] Spec loop sized to the change: `/speckit-specify` amends the owning spec or
      starts a new one, small amendments skip `plan.md`/`tasks.md`, and a `Draft`
      spec's `—` no longer fails CI → [0007-R20](specs/0007-quality-gates/spec.md),
      [constitution 1.1.0](.specify/memory/constitution.md)
- [x] `pubspec.lock` must be what the pinned Flutter resolves — catches Dependabot
      committing a lock generated by a newer SDK than `FLUTTER_VERSION`, which was
      silent before: pub just downgraded whatever the SDK caps and stayed green
      → [0007-R16](specs/0007-quality-gates/spec.md)
- [x] Whole suite runs with no Firebase project and no network
      → [0007-R9](specs/0007-quality-gates/spec.md)
- [x] Firestore + Storage rules written to mirror the client's path scheme
- [x] ARB parity gate: CI fails on any untranslated or stale message

## Milestone 5 — Production readiness *(done)*

Added to cut the gap between "template" and "shippable".

- [x] **Design system** — spacing/radius/duration/breakpoint tokens, semantic
      status colours as a `ThemeExtension` (WCAG AA verified), six brand presets
      re-seeding the whole theme, explicit type scale, every component themed
      → [spec 0008](specs/0008-design-system/spec.md)
- [x] **Environments** — `--dart-define=APP_ENV`, per-environment `AppConfig`,
      corner banner off production, version + environment in Settings
      → [spec 0009](specs/0009-environments/spec.md)
- [x] **Crash reporting** — Crashlytics behind an `ErrorReporter` interface,
      wired to `FlutterError.onError` and the zone guard, no-op in dev
      → [spec 0010](specs/0010-error-reporting/spec.md)
- [x] **Connectivity + automatic sync** — offline banner on every screen, queued
      writes pushed on reconnect → [spec 0011](specs/0011-connectivity/spec.md)
- [x] **Shared UI kit** — `AsyncValueView` plus empty/error/loading states, so a
      screen is not four branches of boilerplate
      → [spec 0012](specs/0012-ui-kit/spec.md)
- [x] **Localisation** — `gen-l10n`, English + Spanish, ICU plurals, persisted
      locale picker, ARB parity enforced in CI
      → [spec 0013](specs/0013-localisation/spec.md)
- [x] **Onboarding** — three-page intro, once per device, gated before auth
      → [spec 0014](specs/0014-onboarding/spec.md)
- [x] **Analytics opt-out now honoured** — a consent decorator, so no call site
      has to remember → [0005-R9](specs/0005-analytics/spec.md)
- [x] **Launches unconfigured** — a setup screen naming the exact commands,
      instead of a startup crash; verified on an iPhone 17 simulator
      → [spec 0015](specs/0015-first-run/spec.md)
- [x] **iOS deployment target raised to 15.0** — `cloud_firestore` requires it,
      and Flutter's scaffold ships 13.0, so a fresh clone could not `pod install`
      → [0015-R10](specs/0015-first-run/spec.md)
- [x] **Crash reports attributed to the signed-in user**, cleared on sign-out
      → [0010-R7](specs/0010-error-reporting/spec.md)
- [x] **`bootstrap()` error wiring is now tested** — extracted into
      `installErrorHandlers` and `reportZoneError`
      → [spec 0010](specs/0010-error-reporting/spec.md)
- [x] **Domain failure copy is localised** — `AuthFailure`/`StorageFailure` codes
      map to ARB strings beside each failure type
      (`auth_failure_messages.dart`, `storage_failure_messages.dart`)
      → [spec 0013](specs/0013-localisation/spec.md)
- [x] **The coverage gate is tested** — parser and threshold logic extracted to
      `tool/coverage_report.dart` → [spec 0007](specs/0007-quality-gates/spec.md)
- [x] **Responsive layout verified at four widths**, including the content-width
      cap → [0008-R12](specs/0008-design-system/spec.md)

## Milestone 6 — Production features *(done)*

- [x] **Firebase emulator suite** — `firebase.json`, opt-in redirection via
      `--dart-define=USE_EMULATORS=true`, and **52 emulator tests** running
      against the real emulator in CI. Closes the "rules untested" gap for both
      Firestore and Storage. → [spec 0016](specs/0016-emulator-and-rules/spec.md)
- [x] **API client** — Dio behind a typed `ApiClient`; every failure arrives as an
      `ApiFailure`, ID token attached per-request, exponential-backoff retry on
      idempotent methods only → [spec 0017](specs/0017-api-client/spec.md)
- [x] **Pagination** — bounded Drift query with a growing window, keyset paging
      for the Firestore pull → [spec 0018](specs/0018-pagination/spec.md)
- [x] **Image picking** — camera/library, downscale + JPEG re-encode, replacing
      the placeholder 1×1 PNG → [spec 0019](specs/0019-media/spec.md)
- [x] **Push notifications** — opt-in only, token registration with rotation
      handling, notification taps opening validated routes
      → [spec 0020](specs/0020-push-notifications/spec.md)
- [x] **Forced-update gate** — a remote version floor that fails open on every
      ambiguous case → [spec 0021](specs/0021-app-updates/spec.md)
- [x] **Deep links** — custom scheme declared on both platforms, `https` filter
      ready for a domain → [0004-R10](specs/0004-routing/spec.md)
- [x] **Accessibility suite** — tap targets, labels, contrast, and 2× text scale
      across every screen. Found four real bugs.
      → [spec 0022](specs/0022-accessibility/spec.md)
- [x] **Golden tests** — 12 design-system goldens, 6 brands × light/dark, in a
      platform-pinned CI job → [spec 0023](specs/0023-visual-regression/spec.md)
- [x] **Project chores** — `flutter_launcher_icons` + `flutter_native_splash`
      config, PR template, issue forms, CODEOWNERS, Dependabot
- [x] **Four production bugs fixed after an audit** — the security rules denied
      both push-token registration and the update-policy read (silently, since
      both swallow their errors); a signed-out device kept its push token; and an
      over-long note either crashed the save or never synced. See
      [spec 0016](specs/0016-emulator-and-rules/spec.md),
      [0020](specs/0020-push-notifications/spec.md), [0002](specs/0002-notes-sync/spec.md).
- [x] **`CLAUDE.md` / `AGENTS.md`** — condensed rules, gates, and known traps for
      coding agents
- [x] **Two CI-only bugs fixed after the first real run** — `lib/` imported
      `drift/native.dart` for a test-only helper, so `flutter build web` had
      never compiled; and `test_rules/package-lock.json` was pinned to a private
      registry CI cannot reach. Both now have guards: a web-compatibility grep in
      CI, and a committed `test_rules/.npmrc`.
      → [0003-R11](specs/0003-local-persistence/spec.md), [spec 0016](specs/0016-emulator-and-rules/spec.md)
- [x] **Dependabot tuned for the Flutter SDK's version pins** — `intl` cannot be
      bumped while `flutter_localizations` pins it, so it is ignored rather than
      reopened weekly. → [spec 0007](specs/0007-quality-gates/spec.md)

---

## Milestone 6b — Airtight data handling *(done)*

Found by probing the reference feature one step past where its tests stopped.

- [x] **A note deleted offline no longer comes back.** Deletes are queued as
      tombstones and pushed by `sync()` before it pulls
      → [0002-R16](specs/0002-notes-sync/spec.md)
- [x] **The local cache cannot outlive its user.** Cleared on every auth
      transition — account deletion and revoked sessions included — not only by
      the sign-out button; the previous user's unsynced notes can no longer be
      uploaded into the next account → [0002-R17, R18](specs/0002-notes-sync/spec.md)
- [x] **Sign-out uploads what it can first, and says what it could not**, with
      the count → [0002-R19, R20](specs/0002-notes-sync/spec.md)
- [x] **Deleting an account deletes its data.** A Cloud Function removes
      everything under `users/{uid}` in Firestore and Storage, tested against
      the real emulators → [0001-R11, R12](specs/0001-authentication/spec.md)
- [x] **Schema migrations are verified** against committed snapshots; schema
      version 2 is the first → [0003-R14, R15](specs/0003-local-persistence/spec.md)
- [x] **Dependency direction is enforced, with no exceptions** — `core/` and
      `database/` may not import a feature, and no feature may import `notes`.
      The three places that did were moved: the analytics opt-out into
      `core/analytics/`, failure copy beside each failure type, and the sync
      settings section into the notes feature
      → `test/architecture/architecture_test.dart`
- [x] **`.claude/settings.json` no longer ships a permission bypass** to every
      fork; it only enables the speckit plugin
- [x] **A guide for adding a feature and removing `notes`**
      → [`docs/your-first-feature.md`](docs/your-first-feature.md)

---

## Milestone 7 — Known gaps

These are deliberate and documented, not oversights. Each is a real task.

- [ ] **Spanish is unreviewed.** Grammatical, but written without a native
      speaker. Review before shipping to a Spanish market.
- [ ] **No RTL locale**, so no RTL layout pass has been done.
- [ ] **No integration tests.** Widget tests cover the screens; nothing runs on
      a device in CI. The emulator suite makes this practical now — see
      [`flutter-skill.md`](flutter-skill.md) for the manual flows, **none of
      which has been run** beyond the first-launch check.
- [ ] **Native push setup is not done.** APNs certificate, entitlements, and the
      Android notification channel are per-app.
      → [spec 0020, Non-goals](specs/0020-push-notifications/spec.md)
- [ ] **Deep links are unverified.** The custom scheme is declared but no flow
      has been run on a device, and App Links need `assetlinks.json` and
      `apple-app-site-association` hosted on a domain you own.
- [ ] **Branding assets are placeholders.** `assets/branding/` is empty by
      design; icons and splash need your artwork before either generator runs.
- [ ] **The API client has no caller.** The notes feature is Firestore-backed, so
      the typed-method shape is unexercised by a real endpoint.
      → [spec 0017, Open questions](specs/0017-api-client/spec.md)
- [ ] **Deployment-target drift is unguarded.** iOS 15.0 / macOS 10.15 satisfy
      today's Firebase plugins. Nothing fails when a plugin upgrade raises the
      bar, except the CI build itself.
      → [spec 0015, Open questions](specs/0015-first-run/spec.md)
- [ ] **One Material compatibility bridge remains.** The app is on Flutter
      3.50.1 and builds on `material_ui` / `cupertino_ui`; nothing imports
      `package:flutter/material.dart` any more. `firebase_ui_auth` 4.0.0 still
      builds on the SDK's copy of Material, which is a second copy and not a
      re-export, so its sign-in and password-reset screens are hosted in
      `FirebaseUiHost`
      (`lib/src/features/auth/presentation/firebase_ui_host.dart`), a wrapper
      around `material_ui`'s `MaterialUiCompatibilityBridge`. The bridge is
      deprecated by design, so that file carries the one justified
      `ignore: deprecated_member_use`. When `firebase_ui_auth` adopts
      `material_ui`, delete the wrapper and retire 0007-R22.
      → [0007-R21, R22](specs/0007-quality-gates/spec.md)
- [ ] **Push still uses the deprecated FCM-token API.** `firebase_messaging` 17
      deprecates `getToken` / `onTokenRefresh` / `deleteToken` in favour of
      `register()` / `onRegistered`, which hand back a Firebase Installation ID
      rather than a token. That changes what is stored under
      `users/{uid}/devices` and what a backend sends to, so it is a change to
      spec 0020, not a rename. The three calls in `push_service.dart` carry a
      justified `ignore` until it is specified; they still work.
      → [spec 0020, Open questions](specs/0020-push-notifications/spec.md)
- [ ] **The app still builds through CocoaPods.** `firebase_ui_auth` 4 dropped the
      plugin that blocked Swift Package Manager and moved to SPM itself, so the
      migration is unblocked but not done, and nobody has read an iOS build log
      since to confirm the old warning is gone.
      → README, "`firebase_ui_auth` brings desktop web-auth plugins"
- [ ] **No backoff on a failed sync.** A reconnect triggers one attempt;
      repeated failure waits for the next transition or a manual tap.
      → [spec 0011, Non-goals](specs/0011-connectivity/spec.md)

## Milestone 8 — Likely next features

Not started. Ordered roughly by how often a real app needs them.

- [ ] Native flavours — `--dart-define` covers Dart; separate app ids, icons, and
      Xcode schemes are native work
- [ ] `integration_test` running against the emulator suite in CI
- [ ] Social sign-in — note the desktop web-auth plugin caveat in
      [spec 0001, Non-goals](specs/0001-authentication/spec.md)
- [ ] Localised date and number formatting (`intl` is already a dependency)
- [ ] Remote Config / feature flags
- [ ] Note attachments, using the storage `attachmentPath` helper
- [ ] Search over notes (needs a client-side compromise or Algolia)
- [ ] Local notifications and a foreground in-app banner
- [ ] Biometric app lock (`local_auth`)
- [ ] An RTL locale, with the layout pass it implies

---

## Working agreements

**Spec first.** Behaviour a maintainer will rely on gets a numbered requirement
in `specs/` *before* the code. The full loop is in
[`specs/README.md`](specs/README.md).

**Every requirement names a test.** A `Draft` spec's `—` is unfinished work and
the checker lets it through; an `Accepted` spec's `—` is a gap that has to explain
itself. That table is the traceability tool; there is nothing to install.

**One command before "done".** `dart run tool/preflight.dart` runs what CI's
`verify` job runs, in the same order, and a test fails if the two drift apart.
→ [0007-R17](specs/0007-quality-gates/spec.md)

**Never reach for a Firebase singleton.** Add a provider to
`firebase_providers.dart` instead. Every test in the suite depends on this
holding. → [0001-R1](specs/0001-authentication/spec.md)

**Justify every lint relaxation.** `analysis_options.yaml` has a comment per
disabled rule explaining why it cannot or should not be satisfied. A bare
disable is a TODO in disguise.

**Justify every coverage exclusion.** Same reasoning, in
`tool/check_coverage.dart`.

**No inline magic numbers in the UI.** Spacing, radii, and durations come from
`design_tokens.dart`; status colours from `AppSemanticColors`. That is what keeps
a rebrand to one enum value. → [spec 0008](specs/0008-design-system/spec.md)

**No hard-coded user-visible strings.** Add a key to `app_en.arb`, translate it in
every other ARB, and read it via `context.l10n`. CI fails on a missing
translation. → [spec 0013](specs/0013-localisation/spec.md)

## Commands

```sh
flutter pub get                      # also runs gen-l10n
dart run build_runner build          # after editing Drift tables
flutter gen-l10n                     # after editing an ARB file

dart run tool/preflight.dart         # every gate below, in CI's order

flutter analyze --fatal-infos --fatal-warnings
dart format lib test tool
flutter test --exclude-tags golden   # what CI runs
flutter test --coverage --exclude-tags golden && \
  dart run tool/check_coverage.dart --min 85

# Goldens are platform-pinned; regenerate after an intentional visual change.
flutter test --tags golden
flutter test --tags golden --update-goldens

# Security rules, against the real emulator.
cd test_rules && npm ci && npm test

# Local emulator suite for the app itself.
firebase emulators:start
flutter run --dart-define=APP_ENV=dev --dart-define=USE_EMULATORS=true

flutter run                                        # dev, real backend
flutter run --dart-define=APP_ENV=staging
flutter build apk --release --dart-define=APP_ENV=prod

# Branding, once assets/branding/ has your artwork.
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```
