# flutter_template

A Flutter starter that is actually finished. Firebase auth and storage, an
offline-first Drift cache, a tested route guard, a real design system,
flavours, crash reporting, localisation, onboarding — and CI that refuses to go
green below 85% coverage.

> **Start here.** This project is **spec-driven**, using the
> [speckit](https://github.com/jeremiahlukus/speckit-skills) plugin: behaviour is
> specified in [`specs/`](specs/) before it is built, every requirement names the
> test that proves it, and **CI fails if that name is wrong**.
> The loop is four commands — `/speckit-specify`, `/speckit-plan`,
> `/speckit-tasks`, `/speckit-implement` — as much of it as the change needs, and
> the rules they check against are in
> [`.specify/memory/constitution.md`](.specify/memory/constitution.md).
> `dart run tool/preflight.dart` runs every gate CI does, in one command.
>
> Before changing anything, read
> [How this template is developed](#how-this-template-is-developed) and the spec
> for the area you are touching. [`task.md`](task.md) tracks what is done, what is
> deliberately not done, and what is known-broken.
>
> **Working with a coding agent?** [`CLAUDE.md`](CLAUDE.md) (aliased as
> [`AGENTS.md`](AGENTS.md)) is the condensed version: the constitution's
> principles by number, the four gates, the `TestHarness` API, and the traps that
> have already caused real bugs in this codebase.

| | |
|---|---|
| **Tests** | 1067 Dart + 52 emulator (rules + functions) + 12 goldens |
| **Line coverage** | 95.1% (85% floor, enforced in CI) |
| **Analyzer** | `very_good_analysis`, zero issues, `--fatal-infos` |
| **Flutter / Dart** | 3.50.1 / 3.14 |
| **Specs** | 24, every requirement mapped to a named test — checked, not trusted |

---

## What this app actually is

A working notes app, built to be the scaffolding you delete. Two screens of real
product sitting on top of the plumbing every app needs.

**The product:** sign in with email, write notes, edit and delete them. Notes
live in Firestore under your account and are cached locally, so the list is
instant and keeps working offline. A profile screen lets you rename yourself and
set an avatar. A settings screen covers theme, accent colour, language, push,
analytics consent, and manual sync.

**Building on it?** [`docs/your-first-feature.md`](docs/your-first-feature.md)
is the ten steps for adding a feature and the list of every place `notes` is
wired in, for when you delete it.

**Why notes?** It is the smallest domain that still exercises everything hard:
a per-user Firestore collection, an offline cache with two-way sync, a paged
list, file upload, and a form. Every pattern you would otherwise have to invent
is already worked out against a feature you can read in ten minutes.

### The one flow worth understanding

Saving a note is where most of the design lives:

```
User taps Save
  └─ NotesController.save()          state → loading
       └─ NotesRepository.save()
            ├─ reject if over the length limits        → NotesFailure
            ├─ write to Drift with pendingSync: true   ← UI updates from here
            ├─ write to Firestore
            │    ├─ success → clear pendingSync
            │    └─ failure → leave it queued, do NOT throw
            └─ return
```

The list renders from **Drift**, never from Firestore directly. That single
decision is why the app works offline, why the UI never waits on a network
round-trip, and why `sync()` has to push before it pulls — a note created offline
would otherwise be deleted as "not on the server" before it was ever sent.

### Where things live

| I want to… | Go to |
|---|---|
| Add a screen | `lib/src/features/<name>/presentation/`, then `lib/src/routing/app_routes.dart` |
| Add a route | `AppRoute` enum → `app_router.dart` → guard truth table in `test/routing/redirect_test.dart` |
| Touch a Firebase SDK | **Don't.** Add a provider in `lib/src/core/providers/firebase_providers.dart` |
| Add a string | `lib/src/l10n/arb/app_en.arb` **and** `app_es.arb`, then `context.l10n.key` |
| Add a colour / spacing / radius | `lib/src/app/theme/` — never inline |
| Add a local table | `lib/src/database/tables.dart`, then `dart run build_runner build` |
| Change a Firestore path | The repository **and** `firestore.rules` **and** `test_rules/` |
| Add a preference | `lib/src/features/settings/setting_keys.dart` + a controller |
| Call your own backend | `lib/src/core/network/` — `ref.read(apiClientProvider)` |

---

## ⚠️ Read this before you run it

**The app needs a Firebase project.** Until you configure one it still launches —
it shows a setup screen naming the exact commands, rather than crashing:

```
┌────────────────────────────────────────────────┐
│  🔥                                            │
│  Firebase setup required                       │
│                                                │
│  This app needs Firebase to run. Auth, notes,  │
│  and file storage all depend on it, so nothing │
│  works until it is configured.                 │
│                                                │
│  Run these once, from the project root:        │
│  ┌──────────────────────────────────────┬───┐  │
│  │ dart pub global activate flutterfire… │ ⧉ │  │
│  ├──────────────────────────────────────┼───┤  │
│  │ flutterfire configure                 │ ⧉ │  │
│  └──────────────────────────────────────┴───┘  │
│  Then stop and rerun the app.                  │
│                                                │
│  ▸ Error details                               │
└────────────────────────────────────────────────┘
```

The placeholder `lib/firebase_options.dart` throws a named
`FirebaseNotConfigured`, and `bootstrap()` catches it. Shipping fake credentials
instead would produce confusing `FirebaseException`s at the first auth call, far
from the actual cause. → [spec 0015](specs/0015-first-run/spec.md)

```sh
flutter pub get                         # also runs gen-l10n
dart run build_runner build             # Drift codegen

dart pub global activate flutterfire_cli
flutterfire configure                   # ← required; regenerates firebase_options.dart

flutter run                             # dev flavour by default
flutter run --dart-define=APP_ENV=staging
```

Two related notes:

- **`tool/stub_firebase_options.dart` is for CI only.** It writes obviously-fake
  credentials so the build matrix can prove the app *compiles* without secrets in
  the repo. Never run it locally; you will overwrite your real config.
- **The tests need none of this.** `flutter test` works on a fresh clone with no
  Firebase project and no network. See [Testing](#testing).
- **iOS targets 15.0**, raised from Flutter's scaffold default of 13.0 because
  `cloud_firestore` requires it. Keep `ios/Podfile` and the Xcode
  `IPHONEOS_DEPLOYMENT_TARGET` in step if you change it.

Then work through [`task.md`](task.md) Milestone 0 to make the template yours
(rename the package, set the bundle id, deploy the security rules).

Start with the rename, and use the tool rather than a `sed` one-liner:

```sh
dart run tool/rename_package.dart your_app     # --dry-run to preview
```

A bare find-and-replace leaves the project **not analyzing** — roughly 65
`directives_ordering` errors, because `package:your_app/...` does not sort where
`package:flutter_template/...` did. The tool replaces, then runs
`dart fix --code=directives_ordering` and `dart format`.

It deliberately does **not** rename `AppDatabase.databaseName`. That constant is
the on-disk SQLite file name, and if this template is replacing an app you have
already shipped, changing it points the new build at an empty database beside the
real one — every user's local data still on disk with nothing referencing it, and
nothing thrown. Milestone 0 has the decision.

---

## Feature matrix

Everything below is implemented and tested unless the Status column says
otherwise.

| Feature | Status | Spec | Entry point |
|---|---|---|---|
| Email auth (sign in / up / reset) | ✅ | [0001](specs/0001-authentication/spec.md) | `features/auth/` |
| Notes CRUD | ✅ | [0002](specs/0002-notes-sync/spec.md) | `features/notes/` |
| Offline cache + two-way sync | ✅ | [0002](specs/0002-notes-sync/spec.md) | `notes_repository.dart` |
| Auto-sync on reconnect | ✅ | [0011](specs/0011-connectivity/spec.md) | `ReconnectSyncCoordinator` |
| Pagination | ✅ | [0018](specs/0018-pagination/spec.md) | `core/paging/` |
| Local database | ✅ | [0003](specs/0003-local-persistence/spec.md) | `database/` |
| Routing + auth guard | ✅ | [0004](specs/0004-routing/spec.md) | `routing/` |
| Onboarding | ✅ | [0014](specs/0014-onboarding/spec.md) | `features/onboarding/` |
| Design system (tokens, brands) | ✅ | [0008](specs/0008-design-system/spec.md) | `app/theme/` |
| Dark mode + accent picker | ✅ | [0008](specs/0008-design-system/spec.md) | `settings_screen.dart` |
| Localisation (en, es) | ✅ | [0013](specs/0013-localisation/spec.md) | `l10n/arb/` |
| Analytics + consent gate | ✅ | [0005](specs/0005-analytics/spec.md) | `core/analytics/` |
| Crash reporting | ✅ | [0010](specs/0010-error-reporting/spec.md) | `core/errors/` |
| Flavours (dev/staging/prod) | ✅ | [0009](specs/0009-environments/spec.md) | `core/config/` |
| File upload + image picking | ✅ | [0019](specs/0019-media/spec.md) | `features/storage/` |
| HTTP client for your backend | ✅ | [0017](specs/0017-api-client/spec.md) | `core/network/` |
| Forced-update gate | ✅ | [0021](specs/0021-app-updates/spec.md) | `features/update/` |
| Push notifications (Dart side) | ⚠️ needs native setup | [0020](specs/0020-push-notifications/spec.md) | `features/push/` |
| Deep links | ⚠️ declared, unverified on device | [0004](specs/0004-routing/spec.md) | manifest + `Info.plist` |
| Security rules + emulator | ✅ | [0016](specs/0016-emulator-and-rules/spec.md) | `test_rules/` |
| Accessibility suite | ✅ | [0022](specs/0022-accessibility/spec.md) | `test/a11y/` |
| Golden tests | ✅ | [0023](specs/0023-visual-regression/spec.md) | `test/goldens/` |
| App icons + splash | ⚠️ config only, no artwork | — | `assets/branding/` |
| Search | ❌ not built | — | — |
| Social sign-in | ❌ not built | [0001](specs/0001-authentication/spec.md) | — |

---

## What you get

**Firebase** — Auth via `firebase_ui_auth` (sign-in, sign-up, password reset, no
custom form to maintain), Firestore, Cloud Storage, Analytics, and Crashlytics.
Every SDK singleton sits behind a Riverpod provider, which is what makes the
whole app testable with no Firebase project.

**Offline-first data** — Drift caches Firestore locally. Reads never touch the
network; writes land locally first and stay flagged until the server confirms.
Sync pushes before it pulls and never clobbers a pending local edit — the two
mistakes that silently lose user data. Queued writes go out automatically when
the network returns.

**A real design system** — spacing, radius, duration, and breakpoint tokens;
success/warning/info colours as a `ThemeExtension` (WCAG AA verified in a test);
six brand presets that re-derive the entire light *and* dark theme from one seed;
an explicit type scale; every Material component themed. Rebranding is one enum
value. → [Theming](#theming)

**Flavours** — `--dart-define=APP_ENV=dev|staging|prod` drives one `AppConfig`.
Dev sends nothing to production analytics or Crashlytics. Non-production builds
carry a corner banner, so nobody demos against the wrong backend.

**App Check** — activated at startup, so requests can prove they come from the
real app rather than a script holding the project's public config. Debug
provider outside production, platform attestation in it, off against the
emulators, and never a reason the app fails to launch. Enforcement is a console
switch you flip once your apps are registered — see `task.md`, Milestone 0.
→ [spec 0025](specs/0025-add-app-check/spec.md)

**Localisation** — `gen-l10n` with English and Spanish, ICU plurals, a persisted
locale picker, and CI that fails on any untranslated or stale message. Every
user-visible string is already in an ARB file, so you are not retrofitting this
later.

**Onboarding** — a three-page intro, once per device, gated *before* auth.

**Routing** — `go_router` with the route guard extracted as a pure function, so
the whole truth table (every route × signed-in/out × auth-resolved/not ×
onboarded/not) is covered by fast unit tests instead of slow widget tests.

**Shared UI kit** — `AsyncValueView` plus empty/error/loading states, so a screen
body is one widget instead of a four-branch switch. Every interactive widget
carries a stable `ValueKey`.

**Analytics** — screen views logged from a router observer, so a new screen is
tracked the moment it has a route. The opt-out in Settings is actually honoured,
via a decorator, so no call site has to remember. Every call swallows its own
failures; analytics is never the reason a save fails.

**Your own backend too** — a typed `ApiClient` over Dio wired to
`AppConfig.apiBaseUrl`. Every failure arrives as an `ApiFailure` with a
`isRetryable` flag, the Firebase ID token is attached per-request, and retries
back off exponentially on idempotent methods only — never a POST.

**Offline-first, and paged** — the notes list is a bounded query with a growing
window, so it stays fast at 2,000 rows. The Firestore pull is keyset-paged.

**Push notifications** — opt-in only (prompting unasked is how you get denied
forever), with token-rotation handling and notification taps opening validated
routes.

**A forced-update gate** — a remote version floor that blocks unsupported builds
and fails open on every ambiguous case, because it is also a kill switch.

**Accessibility, asserted** — tap targets, labels, contrast, and 2× text scale
across every screen. Writing these found four real bugs.

**The emulator suite** — `firebase.json` plus opt-in redirection, and **48
security-rules tests** running against the real emulator in CI. The rules are no
longer just assertion.

**Quality gates** — formatting, codegen freshness, ARB parity, Verification
tables that resolve to real tests, analysis, tests, a coverage floor, security
rules, platform-pinned goldens, and an Android/iOS/web build matrix. One command
runs them locally — `dart run tool/preflight.dart` — and a test fails if it and
the CI workflow ever disagree.

---

## Layout

```
lib/
  main.dart                     one line; calls bootstrap
  bootstrap.dart                Firebase init + error handlers
  firebase_options.dart         placeholder; throws until configured
  src/
    app/
      app.dart                  root widget
      theme/                    tokens, semantic colours, brands, ThemeData
      widgets/                  shared states and banners
    core/
      analytics/                AnalyticsService + consent gate + doubles
      config/                   AppEnvironment, AppConfig, version
      connectivity/            ConnectivityService + fake
      errors/                   ErrorReporter
      logging/                  AppLogger
      network/                  ApiClient, typed failures, interceptors
      paging/                   PageWindow — the growing-window primitive
      settings/                 the keys of the local key/value store
      sync/                     SyncQueues — "upload what is queued", for any feature
      providers/                every Firebase singleton, behind a seam
    database/                   Drift schema and queries
    features/
      auth/                     repository, AppUser, sign-in + profile
      notes/                    the reference feature: Firestore + Drift
      onboarding/               first-run intro
      push/                     PushService, token registration, tap routing
      settings/                 preferences persisted in Drift
      storage/                  Cloud Storage + image picking, with doubles
      update/                   version floor and the update gate
    l10n/
      arb/                      app_en.arb, app_es.arb  ← the source of truth
      generated/                gen-l10n output
    routing/                    routes, guard, analytics observer

specs/                          numbered specs; requirements → tests
docs/your-first-feature.md      adding a feature, and removing the reference one
drift_schemas/                  a frozen snapshot of every database schema version
.specify/                       constitution, spec templates, the Verification checker
.claude/settings.json           enables the speckit plugin (the /speckit-* commands)
task.md                         milestones, known gaps, next features
flutter-skill.md                on-device flows for what widget tests can't reach
functions/                      Cloud Functions: deletes a user's data with their account
test_rules/                     Node: rules and functions tests vs the emulator
tool/preflight.dart             every CI gate in one command, kept equal to CI by test
tool/preflight_plan.dart        its step list, unit tested against ci.yaml
tool/check_coverage.dart        the coverage gate
tool/coverage_report.dart       its parser, unit tested
tool/main_dev.dart              QA entrypoint (flutter_skill)
tool/stub_firebase_options.dart CI-only credential stub
l10n.yaml                       gen-l10n config
firebase.json                   emulator ports and rule file paths
firestore.rules, storage.rules  mirror the client's path scheme
assets/branding/                your icon and splash art goes here
```

---

## Testing

```sh
dart run tool/preflight.dart      # everything CI's verify job runs, in CI's order

flutter test                      # just the suite, while iterating
flutter test --coverage && dart run tool/check_coverage.dart --min 85
```

Preflight is the one to run before a change is "done". It formats, rebuilds
generated code, checks translations and web compatibility, resolves the
Verification tables, analyzes, tests, and enforces the coverage floor — the same
eight checks as CI, in the same order. It adds the security-rules suite when a
rules file changed (`--rules` forces it) and the goldens with `--goldens`. See
[One command for the gates](#one-command-for-the-gates).

One check is worth calling out because it tests the documentation rather than the
code: `.specify/scripts/check_verification.py` resolves every spec's Verification
table against the filesystem, so a renamed test fails the build instead of leaving
a row that still reads as proof. See
[The Verification table is checked, not trusted](#the-verification-table-is-checked-not-trusted).

The suite needs **no Firebase project and no network**. That is the design
constraint everything else follows from:

| Layer | Test double |
|---|---|
| Auth | `firebase_auth_mocks` → `MockFirebaseAuth` |
| Firestore | `fake_cloud_firestore` → `FakeFirebaseFirestore` |
| Drift | `NativeDatabase.memory()` |
| Cloud Storage | `InMemoryStorageRepository` (no fake exists; this template ships one) |
| Analytics | `RecordingAnalyticsService` |
| Crashlytics | `RecordingErrorReporter` |
| App Check | `RecordingAppAttestation` |
| Connectivity | `FakeConnectivityService` (drive `goOffline()` / `goOnline()`) |
| HTTP | Dio's `HttpClientAdapter` seam — the real interceptor chain runs |
| Image picking | `FakeImageSourceService` |
| Push | `FakePushService` (drive permission, tokens, taps) |
| Package info | injected `PackageInfo` |
| Firebase Core | `setupFirebaseCoreMocks()` |

**Security rules are the exception.** They cannot be tested in Dart — the fakes
support neither custom functions nor `request.resource`, and these rules use
both. `test_rules/` runs them against the real emulator instead:

```sh
cd test_rules && npm ci && npm test
```

Needs **JDK 21+** — the emulators are JVM processes and firebase-tools 15 dropped
older runtimes. CI pins 21 for that job; the Android build job stays on 17, which
is what its toolchain wants.

`test/helpers/test_helpers.dart` wires all of it into one `TestHarness`, so a
widget test is three lines:

```dart
final harness = TestHarness.create(user: testUser());
await harness.pumpApp(tester);
expect(find.text('Notes'), findsOne);
```

Named parameters cover everything the harness already overrides — `environment`,
`config`, `network`, `packageInfo`, `mockAuth`, `database`, `onboardingCompleted`.
Supplying one of those through `extraOverrides` instead would override the same
provider twice, which Riverpod rejects.

```dart
// Offline, staging, first run.
final harness = TestHarness.create(
  user: testUser(),
  network: NetworkStatus.offline,
  environment: AppEnvironment.staging,
  onboardingCompleted: false,
);
```

### Coverage exclusions

Six patterns are excluded from the total, each justified in
`tool/check_coverage.dart`:

| Excluded | Why |
|---|---|
| `*.g.dart`, `*.freezed.dart`, `generated_plugin_registrant.dart` | Build output. Tested through the code that uses it. |
| `firebase_options.dart` | Placeholder that throws until configured. |
| `database/tables.dart` | Drift's column getters (`text()()`) are evaluated by the **generator** at build time and are unreachable at runtime, so they report 0% however well the schema is tested. The schema is covered in `test/database/tables_test.dart`, which asserts on the generated table info. |

Keep that list short. Every entry is a place the real number can drift while the
gate stays green.

Coverage fell from 97.9% to 93.9% when the platform-bound features landed
(`image_picker`, `firebase_messaging`, emulator redirection). Those lines reach a
platform channel and cannot execute under `flutter test` — the interfaces in front
of them are fully covered, and the doubles behind those interfaces are what every
other test uses. Excluding them would flatter the number without adding
confidence.

---

## Theming

Everything visual is decided in `lib/src/app/theme/`. A screen never constructs a
colour, a radius, or a duration inline.

### Rebranding is one value

```dart
enum AppBrand {
  indigo('Indigo', Color(0xFF3D5AFE)),   // ← change the seed
  ...
  static const fallback = AppBrand.indigo;
}
```

Material 3 derives the entire scheme — light *and* dark, every surface, every
container — from that one colour. Six presets ship, and the picker in Settings
re-seeds the theme in place, which is the fastest way to check the design system
actually holds together.

### Tokens, not magic numbers

```dart
Padding(padding: AppSpacing.pagePadding)                  // 16
SizedBox(height: AppSpacing.lg)                            // 24
BorderRadius: AppRadius.mdAll                              // 12
AnimatedContainer(duration: AppDurations.quick)            // 200ms
```

Durations are named by *intent* (`instant`, `quick`, `moderate`), so "make it
snappier" is one edit here rather than a hunt through the widget tree. The
spacing scale is tested to be strictly ascending and whole-pixel.

### Status colours Material does not give you

`ColorScheme` has `error` and nothing else. Reaching for `Colors.green` breaks in
dark mode, so success/warning/info live in a `ThemeExtension`:

```dart
final colors = AppSemanticColors.of(context);
Container(color: colors.successContainer);
Text('Saved', style: TextStyle(color: colors.onSuccessContainer));
```

Theme-aware, animated with the rest of the theme, and **every foreground/background
pair is verified against WCAG AA (4.5:1) in a test**. A status colour nobody can
read is worse than no status colour.

`AppSemanticColors.of` falls back to the light palette rather than throwing, so a
missing extension degrades to readable colours instead of crashing a screen.

### Responsive by breakpoint, not by guesswork

```dart
if (AppBreakpoints.of(context).isWide) { ... }

ConstrainedBox(
  constraints: BoxConstraints(maxWidth: AppBreakpoints.maxContentWidth),
  child: ...,
)
```

Breakpoints match Material 3's window size classes. Wide windows get a centred
column — a text field spanning a desktop monitor is measurably harder to read.

### Component themes

`AppTheme` themes app bars, inputs (with a visibly emphasised focus state), all
four button types, cards, chips, dialogs, bottom sheets, list tiles, snack bars,
dividers, progress indicators, navigation bars, tooltips, and page transitions.
Every tappable control is tested to meet the 48dp Material touch-target minimum.

The type scale is spelled out rather than left to the default, so swapping in
`google_fonts` is a single edit in `AppTheme._textTheme`.

→ [spec 0008](specs/0008-design-system/spec.md)

---

## Design decisions worth knowing

These are the non-obvious ones — each is a trap that cost real debugging time, and
each is now pinned by a regression test. If you are about to "simplify" one of
them, read this first.

### `authStateChanges()` uses `Stream.multi`, not `async*`

An `async*` generator suspended in `await for` over a broadcast stream that never
closes **cannot be cancelled**. `cancel()` hangs forever and the subscription
leaks — in this app, the router's listener. `Stream.multi` provides an explicit
`onCancel` that forwards straight upstream.

The same method also **seeds its current value**, because
`FirebaseAuth.authStateChanges()` is a broadcast stream: a subscriber arriving
after the SDK has settled gets nothing until the *next* transition, which leaves
the router stuck in its loading state on a warm start. Consecutive duplicates are
filtered so the seed costs nothing when the SDK does replay.

→ [spec 0001](specs/0001-authentication/spec.md)

### `updatedAt` is always UTC, and Drift stores datetimes as text

`Timestamp.toDate()` returns **local** time. Without explicit normalisation, a
note round-tripped through Firestore compares unequal to itself, and every
change-detection check based on `updatedAt` becomes unreliable.

Drift compounds this: its default datetime format is unix **seconds**, which
truncates sub-second precision and drops the timezone. Since `updatedAt` is the
basis of sync conflict resolution, the default quietly corrupts the one field the
sync logic depends on. `DriftDatabaseOptions(storeDateTimeAsText: true)` fixes it.

→ [spec 0002](specs/0002-notes-sync/spec.md), [spec 0003](specs/0003-local-persistence/spec.md)

### Sync pushes before it pulls, and never clobbers a pending write

Two ways a naive offline cache silently loses data:

1. **Pull-first** deletes a note created offline as "not on the server" before
   ever sending it.
2. **Blind cache replacement** discards local edits the server has not seen.

The second invariant lives in `AppDatabase.replaceNotes` — in the *database*
layer, not the repository — so no future caller can forget it.

A delete is queued the same way a save is. The note vanishes from every read at
once, and the row stays behind as a tombstone until the server confirms — `sync()`
pushes it before pulling, and `replaceNotes` will not re-insert it. Dropping the
row instead looks equivalent and is not: the server still has the note, so the
next pull brings it back.

### The local cache has exactly one owner

Cached rows carry no user id. `notesCacheOwnerProvider` hands the cache to
whoever is signed in on **every** auth transition and clears it first if it was
someone else's — recorded in the database, so a session that ended while the app
was closed is caught on the next launch. Clearing from the sign-out button, which
is where this started, misses account deletion and revoked sessions, and the next
user's sync then uploads the last user's unsynced notes into their own account.
The repository stays null until the hand-over has finished.

Signing out is the one case where that clear costs something, so it uploads
first: every feature with a queue registers with `SyncQueues`, the profile
screen asks them all to flush, and only what still could not be sent is counted
in the confirmation.

### Deleting an account deletes its data, on the server

`user.delete()` removes the sign-in and nothing else. The rest cannot be done
from the client — the delete can fail with `requires-recent-login` after the
data is gone — so `functions/index.js` does it on the auth "user deleted"
trigger: everything under `users/{uid}`, in Firestore and Storage. Its test runs
the real function in the emulator. **It has to be deployed** (Milestone 0).

→ [spec 0002](specs/0002-notes-sync/spec.md)

### Nothing outside `firebase_providers.dart` may touch a Firebase singleton

Every test in the suite depends on this holding. If you need a new Firebase
service, add a provider — do not call `.instance` from a feature.

→ [spec 0001](specs/0001-authentication/spec.md)

### Reading remote documents tolerates bad data

`Note.fromFirestore` uses `is` checks rather than casts. A stray number where a
string belongs is data to ignore, not an exception to propagate — one malformed
document should not break the whole list.

### Connectivity seeding, and a synchronous-throw trap

`PlatformConnectivityService` seeds its stream so a late subscriber is not left
waiting for the next change — the same fix as the auth stream, and it uses
`Stream.multi` for the same cancellation reason.

The subtle part: the first version chained
`checkConnectivity().then(...).catchError(...)`. A platform implementation that
throws **synchronously** escapes before `catchError` is attached, so the
subscriber received *no seed at all*. Routing through `currentStatus()`, which
has a real `try`/`catch`, fixes it. A test pins this.

Status is also de-duplicated: switching wifi→ethernet is a platform event but not
a status change, and re-emitting would re-trigger every reconnect listener.

### Reconnect sync fires on the transition, never the initial emission

`ReconnectSyncCoordinator` tracks the previous status and only syncs on a genuine
offline→online transition. Syncing on the initial emission would hit Firestore on
every cold start. A `_syncing` flag stops a flapping connection starting
overlapping syncs.

### Analytics consent is a decorator, and `setUserId` is special

`ConsentGatedAnalyticsService` wraps the real implementation, so consent is
checked in exactly one place and a new feature cannot forget it. The check is a
**callback**, not a captured bool, so a mid-session opt-out takes effect on the
very next event.

`setUserId` is forwarded even when disabled — with a null id. Suppressing the
call instead would leave the previous user attached to the analytics session,
which is the opposite of honouring an opt-out.

### The environment fails towards dev, never towards prod

`AppEnvironment.decode` resolves an unrecognised value to `dev`. A typo in a CI
variable should produce a harmless build, not one that believes it is production
and starts writing real analytics and crash reports.

### Onboarding defaults to "already seen" while loading

`onboardingCompletedProvider` returns **true** until the stored flag resolves.
A genuinely first-run user waits one invisible frame; defaulting the other way
would flash the intro at every returning user on every cold start.

### Domain objects take their fallback copy as an argument

`Note.titleOr(fallback)` rather than `Note.displayTitle` returning a hard-coded
`'Untitled note'`. A domain object has no `BuildContext`, so the localised
placeholder has to come from the UI layer. `displayTitle` survives for logs and
`toString`.

### A paged reactive list grows a window; it does not accumulate pages

Drift streams re-emit on every write, so the usual "append the next page to a
list" approach fights the query. `PageWindow` instead tracks *how many rows the
UI wants*, and the query re-runs bounded to that.

It deliberately holds **no total**. Whether more exists is already implied by the
result — a query returning fewer rows than the window has hit the end — so
`hasMoreAfter(loaded)` needs no second query and no second source of truth.

Three bugs came from getting this wrong first, all worth knowing:

1. A count provider **pushed** its total into a window provider that the notes
   provider also watched. A provider writing to a provider it watches re-enters
   its own build; the whole suite hung.
2. The scroll handler called `ref.read` on an auto-dispose provider — building
   and tearing down a Drift stream on *every scroll frame*.
3. A trailing "loading more" spinner shown whenever more exists sits parked at
   the bottom of every long list, implying work that is not happening — and
   stops `pumpAndSettle` from ever settling. With a SQLite-backed list a page is
   never genuinely in flight, so there is no spinner at all.

### Retries never replay a POST

`ApiFailureKind.isRetryable` lives on the failure, so the retry interceptor and a
retry button in the UI can never disagree. On top of that,
`RetryInterceptor.idempotentMethods` excludes POST and PATCH: replaying a POST
can create two records or double-charge a card.

The ID token is read per-request rather than cached — Firebase already caches it
until near expiry, so a local cache would only add a class of 401 that looks like
a backend bug.

### The update gate fails open on every ambiguous case

An unparseable version, a missing policy document, a permissions slip, an offline
launch — all resolve to "no update information". This is a remote kill switch, so
the only path to blocking a user is an explicitly-parsed floor above an
explicitly-parsed current version.

### Push has two gates, not one

The OS answers "may we send?"; the stored preference answers "does the user want
us to?". Both must be true to register a token. Conflating them means a user who
turns notifications off in-app keeps receiving them until they find system
settings.

Token rotation is handled explicitly. Register once at sign-in and a reinstall or
restore silently stops delivery, with no error anywhere.

### Security rules could not be tested in Dart, so they are not

`fake_firebase_security_rules` supports neither custom functions nor
`request.resource`, and these rules use both — verified by experiment: the real
file parses and then denies the owner's own read. Rewriting production rules to
suit a limited fake would trade real security for testability, so `test_rules/`
runs the real emulator instead.

### A new Firestore path needs a new rule, or it fails silently

Every path the app touches must be matched by `firestore.rules`, and the
catch-all at the bottom denies everything else. Two features shipped broken
because of this: push-token registration wrote to `users/{uid}/devices/{token}`
and the update gate read `config/app_update`, neither of which any rule matched.

The reason it went unnoticed is worth internalising: **both call sites swallow
their errors on purpose.** A failed token registration is not worth interrupting
the user for, and the update policy fails open by design. So the writes were
denied, the catch blocks logged a warning nobody read, and both features were
simply inert in production while every Dart test passed — because
`FakeFirebaseFirestore` does not apply rules unless you ask it to.

If you add a Firestore path: add the rule, and add a case to `test_rules/`.
That suite is the only thing that would have caught this.

### Nothing in `lib/` may import a native-only library

One `dart:ffi` import reachable from `lib/` makes `flutter build web` fail to
compile, and **`flutter analyze` says nothing about it** — the first sign is a red
build matrix. That happened here: `AppDatabase.memory()` was a convenience
factory in `lib/`, and `package:drift/native.dart` dragged `dart:ffi` in behind
it. The web build had never worked.

The in-memory database now lives in `test/helpers/test_database.dart`, and CI
greps `lib/` for `dart:ffi`, `dart:mirrors`, and `drift/native.dart` before it
bothers analyzing; preflight runs the same check locally. Use `drift_flutter`'s
`driftDatabase()` in production code — it handles every platform, web included.

`dart:io` is deliberately **not** on that list. It compiles for web and throws at
runtime, so banning it broke forks whose production code touches the filesystem
without protecting anything the `Build web` job does not already answer.

### Every interactive widget carries a `ValueKey`

Not decoration. It is what lets integration drivers target a specific row instead
of guessing at screen coordinates, which is the largest source of flaky manual QA.
The full key map is in [`flutter-skill.md`](flutter-skill.md).

### Lint relaxations are all justified in place

`analysis_options.yaml` carries a comment per disabled rule explaining why it
cannot or should not be satisfied — e.g. `prefer_initializing_formals` is
unsatisfiable because Dart forbids named parameters starting with `_`, and
`specify_nonobvious_property_types` because Riverpod 3 keeps its provider types in
a separate `misc.dart` export. A bare disable is a TODO in disguise.

---

## Known limitations

Things that will bite you, documented so you do not rediscover them.

### `firebase_auth_mocks` and `firebase_ui_auth` cannot be driven together

On a successful sign-in, `firebase_ui_auth` reads
`UserCredential.additionalUserInfo`; `firebase_auth_mocks` throws
`UnimplementedError` from that getter. **The sign-in form therefore cannot be
submitted in a widget test.**

The workaround is structural: the analytics side effects live in the static
handlers `TemplateSignInScreen.recordSignIn` / `.recordSignUp`, which are unit
tested directly. Everything else about the screen (rendering, branding, layout at
three widths, the signed-in redirect) is covered normally.

The same package also **cannot model an anonymous account being upgraded to a
permanent one** — and it fails by crashing, not by returning something wrong.

`MockUser.linkWithCredential` returns `MockUserCredential(false, mockUser: this)`,
while `MockUserCredential` asserts `mockUser.isAnonymous == isAnonymous`. Link an
anonymous user and those contradict, so the call throws:

```
_AssertionError: 'package:firebase_auth_mocks/src/mock_user_credential.dart':
Failed assertion: line 10 pos 16:
'mockUser == null || mockUser.isAnonymous == isAnonymous': is not true.
```

(Verified against `firebase_auth_mocks` 0.15.2.) `MockUser._isAnonymous` is also
`final` with no setter, so even without the assert the user could never transition.
Do not read the crash as a bug in your own linking code.

If your app offers "try it without an account, sign up later", the link step is
not unit-testable with these fakes. The options, in the order worth trying:

1. **Test the seam, not the SDK.** Put the linking behind your own method on
   `AuthRepository` and fake *that* — the same move already used for
   `StorageRepository`. Your orchestration gets covered; the one SDK call does not.
2. **Test it against the Firebase Auth emulator**, alongside the Firestore rules
   suite in `test_rules/`. Real linking semantics, at the cost of an emulator run.
3. **Cover it on-device**, per [`flutter-skill.md`](flutter-skill.md).

What does not work is asserting on it in a widget test and believing the result.

### `firebase_ui_auth` brings desktop web-auth plugins you cannot drop

`firebase_ui_auth` is the one auth UI package, and it pulls native desktop
plugins in transitively whether or not you use social sign-in:

```
firebase_ui_auth → firebase_ui_oauth → flutter_web_auth_2 → desktop_webview_window
                                                          → window_to_front
```

Confirm it yourself with `flutter pub deps --style=compact | grep flutter_web_auth_2`.

Until `firebase_ui_auth` 4 this chain ended in `desktop_webview_auth`, which had
no Swift Package Manager support, so every iOS and macOS build printed:

```
The following plugins do not support Swift Package Manager for ios:
  - desktop_webview_auth
This will become an error in a future version of Flutter.
```

`firebase_ui_auth` 4 replaced that plugin with the chain above and, per its
changelog, moved to Swift Package Manager itself ("migrate to Swift Package
Manager", "drop CocoaPods"). So the blocker this section used to describe is
gone upstream. This app still builds through CocoaPods — there is a `Podfile` —
and CI's iOS job passes that way; moving the app to SPM is now possible rather
than done, and nobody has read a device build log to confirm the warning no
longer prints.

What still holds either way:

- **These plugins are not optional** while `firebase_ui_auth` is a dependency.
  If a native plugin in that chain ever blocks you — SPM-only, a platform you
  do not ship — the way out is replacing `firebase_ui_auth` with hand-rolled
  auth screens over `firebase_auth`. The package is a convenience, and
  `TemplateSignInScreen` is the only place it is used.
- `firebase_ui_oauth_google` is separately not included — social sign-in needs
  per-app provider setup — but adding it changes nothing here. The transitive
  dependencies are already present.

### There is no fake for Cloud Storage

Unlike Auth and Firestore, nothing equivalent exists. `StorageRepository` is
therefore an interface with two implementations: `FirebaseStorageRepository`
(tested with `mocktail`) and `InMemoryStorageRepository` (a `Map`, with a
`failWith` hook for error paths).

One test compares the two implementations' path output directly. That is the only
cheap defence against the client and `storage.rules` drifting apart — if they do,
uploads land somewhere the rules do not protect, and nothing fails loudly.

### `flutter_skill`'s tap overlay throws on every tap

The QA harness's own tap-visualisation painter crashes:

```
'dart:ui/painting.dart': Failed assertion: line 346 pos 12: is not true.
#2  Color.withOpacity
#3  _ParticleEffectPainter._drawActionParticles (package:flutter_skill/flutter_skill.dart:4199)
```

It computes `withOpacity(0.8 * (1 - progress))`, which goes negative once
`progress` exceeds 1, and `withOpacity` asserts its argument is within 0..1. The
result is an "Uncaught framework error" box per frame for the duration of the
animation, on **every** driven tap.

Nothing in this app is involved — it is `flutter_skill`'s indicator overlay
painting itself. It matters only because it looks exactly like an app crash in
the run log while you are trying to read that log for real failures. Turn the
overlay off before driving a flow:

```
ext.flutter.flutter_skill.disableIndicators
```

or pass `FlutterSkillBinding.ensureInitialized(autoEnableIndicators: false)` in
`tool/main_dev.dart`. Verified against `flutter_skill` 0.9.36.

Two smaller quirks from the same package, so you do not misdiagnose them as
missing keys: `inspectInteractive` reports the route *underneath* a pushed
screen, and it does not resolve a tappable `TextSpan` inside a `RichText` (the
"Register" link on the sign-in screen). Use `getTextContent` for the former and
`tapAt` for the latter.

### Widget tests and `pumpAndSettle`

A `CircularProgressIndicator` is a perpetual animation, so `pumpAndSettle` times
out rather than settling. `TestHarness.pumpApp` resolves the async providers the
first frame reads *before* pumping. Tests that deliberately assert on a loading
state pump the screen directly instead.

Relatedly: `MockUser` substitutes a live imgur URL when `photoURL` is null, and a
`NetworkImage` in a widget test fails with an HTTP 400. `testUser()` supplies a
`memory://` URL so the same code path runs offline.

---

## Deliberately not done

Tracked here rather than quietly omitted. The full list, with notes on how to
close each one, is [`task.md`](task.md) Milestone 7.

| Gap | State |
|---|---|
| **Spanish is unreviewed** | Grammatical, but written without a native speaker. Review before shipping to a Spanish market. |
| **No RTL locale** | Both shipped locales are LTR, so no RTL layout pass has been done. |
| **On-device flows** | [`flutter-skill.md`](flutter-skill.md) documents the manual flows; only the first-launch flow has been run. Every other result cell reads `⏳ NOT RUN` and should stay that way until someone actually runs it. |
| **Integration tests** | Widget tests cover the screens; nothing runs on a device in CI. |
| **Deployment-target drift** | iOS 15.0 / macOS 10.15 satisfy today's Firebase plugins. Nothing fails when an upgrade raises the bar, except the CI build itself. |
| **No sync backoff** | A reconnect triggers one attempt; repeated failure waits for the next transition or a manual tap. |
| **Native push setup** | APNs certificate, entitlements, and the Android notification channel are per-app. The Dart side is complete and tested. |
| **Deep links unverified** | The custom scheme is declared on both platforms but no flow has run on a device. App Links additionally need files hosted on your domain. |
| **Branding is empty** | `assets/branding/` ships no artwork on purpose — a template putting its own logo in your store listing is worse than a build error. |
| **The API client has no caller** | Notes are Firestore-backed, so the typed-method shape is unexercised by a real endpoint. |
| **One compatibility bridge** | The app builds on `material_ui`; `firebase_ui_auth` 4.0.0 still builds on the Material inside the Flutter SDK, so its screens sit in `FirebaseUiHost`, which carries one justified `ignore`. Delete it when `firebase_ui_auth` adopts `material_ui`. |

Not included, and probably wanted eventually: native flavours (separate app ids
and Xcode schemes), social sign-in, localised date formatting, Remote Config.
See [`task.md`](task.md) Milestone 8.

---

## How this template is developed

**Spec-first.** Behaviour a maintainer will rely on gets a numbered requirement
in [`specs/`](specs/) *before* the code, and every requirement names the test that
proves it. This is the single most important thing to understand before changing
anything here.

### Why bother

Six months from now, "why does sync push before it pulls?" has an answer you can
read, and a test that fails if someone changes their mind without changing the
spec. The specs are also where the *rejected* options live — which is usually the
part that stops a well-meaning simplification from reintroducing a bug.

### The rules are written down

[`.specify/memory/constitution.md`](.specify/memory/constitution.md) holds the
seven principles this repo is actually governed by — spec before code, every
requirement names its test, four gates, the suite needs nothing, offline by
default, localised/accessible/themed by construction, and a fork must not have to
edit the template. `/speckit-plan` checks a design against them before any code is
written, which is the difference between a written-down rule and an enforced one.

Nothing in that file is new. It is the same guidance that was already spread
across this README and `CLAUDE.md`, collected so a tool can read it.

### The loop

Driven by the [speckit](https://github.com/jeremiahlukus/speckit-skills) plugin —
[spec-kit](https://github.com/github/spec-kit)'s lean loop, adapted.
`.claude/settings.json` enables it, so a Claude Code session in this repo has the
commands without any copy of them living here:

| Step | Command | Produces |
|---|---|---|
| 1 | `/speckit-specify <description>` | numbered requirements — in the spec that owns the area, or a new `spec.md` |
| 2 | `/speckit-plan` | `plan.md` — the design, checked against the constitution |
| 3 | `/speckit-tasks` | `tasks.md` — ordered, tests before code, gates last |
| 4 | `/speckit-implement` | the code and its tests, then the spec marked `Accepted` |

`/speckit-constitution` amends the rules.

**Most changes are amendments, and the loop is shorter for them.**
`/speckit-specify` decides *amend or new* before it allocates anything. A change
to an area a spec already owns appends requirements to that spec; only a change
no spec owns gets a new number and a branch, and the script picks both.

| Change | Path |
|---|---|
| A requirement or two, no design decision | `/speckit-specify` → `/speckit-implement` |
| A design decision is being made | add `/speckit-plan` and `/speckit-tasks` |
| No spec owns the area | the full loop, with a new number |

The commands are a convenience, not a requirement: a spec written by hand in the
same format is a spec. They exist so the parts people forget — the numbering, the
Verification table, closing the spec out — are not the parts you have to
remember. Running the gates is not on that list any more: that is
`dart run tool/preflight.dart`.

### Anatomy of a spec

Each spec is a directory, `specs/NNNN-slug/`:

| File | What it is |
|---|---|
| `spec.md` | **What and why** — context, requirements, non-goals, Verification, open questions |
| `plan.md` | **How** — the design and the trade-offs taken |
| `tasks.md` | Ordered work items. Working state — git-ignored, gone once the change merges |

Inside `spec.md`:

| Section | What goes in it |
|---|---|
| **Status** | `Draft` / `Accepted` / `Superseded by NNNN` |
| **Context** | The problem. Why the obvious approach is not enough. |
| **Requirements** | Numbered, individually testable. `MUST` / `SHOULD` / `MAY`. |
| **Non-goals** | What this deliberately does not do, so scope creep is visible. |
| **Verification** | Requirement ID → the test that proves it, or `—` if unproven. |
| **Open questions** | Known unknowns. Empty is a valid answer. |

Requirement IDs are `<SPEC>-R<n>` — `0002-R5` is the fifth requirement of spec
0002. They are permanent: never renumbered, retired by marking superseded. Grep is
the traceability tool; there is nothing to install. Start a new spec with
`/speckit-specify`, or by hand from
[`.specify/templates/spec-template.md`](.specify/templates/spec-template.md).

### The Verification table is checked, not trusted

This is the part that makes the rest worth doing.

A table mapping requirements to tests is only as good as its freshness, and it
rots in the one way you cannot see: **rename a test and the row still reads as
proof.** So `.specify/scripts/check_verification.py` resolves every row in every
spec against the filesystem. CI runs it as its own step, `Verify every requirement
names a real test`, ahead of analyze — it takes seconds, and a stale spec is worth
knowing about before a twenty-second analyze.

The checker is **vendored** from
[speckit-skills](https://github.com/jeremiahlukus/speckit-skills), which is its
source of truth; CI needs the file in-repo, so the copy records its version in
`.specify/verification.json` and `/speckit-init` reports when it is behind.

| It fails if | Because |
|---|---|
| A requirement has no Verification row, or a row has no requirement | The table drifted from the spec above it |
| A named test is not in the file the row points at | The test was renamed, moved, or never existed |
| A repo path in a row does not exist | The file moved and the row did not |
| An `Accepted` spec leaves a requirement at `—` with no reason | Shipped and unexplained is indistinguishable from forgotten |
| An `Accepted` spec's `—` count grows past its budget | A reasoned gap is still a gap, and a new one should be a visible decision |
| The count of unverifiable rows grows | See below |

A `—` in a **`Draft`** spec is the exception: it is listed on every run and never
fails. That is what lets a spec be pushed for review before its tests exist. The
allowance ends when `/speckit-implement` marks the spec `Accepted`.

Strictness is deliberately uneven. Dart and JS test names are quoted literals, so
the quotes are required — that is what catches a rename from `bounced off the
intro` to `bounced off the intro (v2)`, which a substring check passes as a
prefix. YAML step names and prose citations have no such shape and fall back to a
substring, because **a gate that produces false failures is a gate someone
disables**, and being wrong in that direction costs more than the precision buys.

Some rows genuinely cannot name a test — they cite a constant, a code path, or the
fact that the suite runs at all. Rather than force a fake test name, the *count* of
those is pinned in `.specify/verification.json`. Lowering it never fails; raising it is a
deliberate edit visible in the diff. Same for the two hard-gate counts, which are
zero here: a fork that deletes features the inherited specs verify will need to
raise them, then drive them back down.

**What it found on its first run**, which is the argument for it rather than a
hypothetical:

- `0014-R5` and `0014-R6` named two tests that **had never existed**. The
  onboarding-precedence requirements had been reading as proven since the spec was
  written; the guard's `onboardingCompleted` branch was untested because the test
  file's helper never passed it. Those tests exist now.
- `0007-R2` cited a symbol renamed from `_excluded` to `excluded`.
- `0015-R9` named a test renamed the day before.
- `0023-R5` still said `macos-latest` after the goldens runner was pinned.
- Four more rows had shortened a test name without marking the truncation.

It then caught its own rot the same afternoon: renaming one of its own tests left
`0007-R14` pointing at a name that no longer existed, and the suite went red on the
next run. → [0007-R11 … R15](specs/0007-quality-gates/spec.md)

### One command for the gates

```sh
dart run tool/preflight.dart              # every gate; rules suite if a rules file changed
dart run tool/preflight.dart --rules      # force the rules suite
dart run tool/preflight.dart --goldens    # also compare goldens (macOS)
```

"The gates" used to be a list retyped into six documents, and no two copies
agreed: CI ran eight checks and the lists people worked from named four. A change
could pass every documented gate locally and fail on push — on formatting, on
stale generated code, or on a Verification row.

Preflight is the one list, and it is kept honest the same way the Verification
tables are. `test/tool/preflight_test.dart` reads `ci.yaml`, so adding a step to
the CI `verify` job fails the suite until preflight runs it too, or records in
`ciOnlySteps` why it cannot. Four steps are excused today: two are runner setup,
one uploads an artefact, and the lockfile check only means something on the
Flutter version CI pins.

It fixes what it can instead of reporting it — formatting is applied, generated
code is rebuilt — and lists anything it changed so you commit it. CI still only
checks. → [0007-R17 … R20](specs/0007-quality-gates/spec.md)

### Reading order

If you are new to the codebase — human or otherwise — read these three first.
They explain most of the surprising decisions:

1. [0002 · Offline-first notes sync](specs/0002-notes-sync/spec.md) — the core data
   flow, and the two ways a naive version silently loses user data.
2. [0007 · Quality gates](specs/0007-quality-gates/spec.md) — what "green" means here.
3. [0008 · Design system](specs/0008-design-system/spec.md) — why there are no inline
   colours or magic numbers.

### The full index

| # | Spec | Covers |
|---|---|---|
| [0001](specs/0001-authentication/spec.md) | Authentication | Auth stream, `AppUser`, failure mapping |
| [0002](specs/0002-notes-sync/spec.md) | Offline-first notes sync | Push-before-pull, pending writes |
| [0003](specs/0003-local-persistence/spec.md) | Local persistence | Drift schema, UTC timestamps |
| [0004](specs/0004-routing/spec.md) | Routing and guards | Redirect truth table, deep links |
| [0005](specs/0005-analytics/spec.md) | Analytics | Consent gate, screen-view observer |
| [0006](specs/0006-file-storage/spec.md) | File storage | Path scheme, in-memory double |
| [0007](specs/0007-quality-gates/spec.md) | Quality gates | Coverage floor, exclusions, preflight, the Verification checker |
| [0008](specs/0008-design-system/spec.md) | Design system | Tokens, semantic colours, brands |
| [0009](specs/0009-environments/spec.md) | Environments | Flavours, `AppConfig`, banners |
| [0010](specs/0010-error-reporting/spec.md) | Error reporting | Crashlytics behind an interface |
| [0011](specs/0011-connectivity/spec.md) | Connectivity | Offline banner, reconnect sync |
| [0012](specs/0012-ui-kit/spec.md) | Shared UI kit | `AsyncValueView`, empty/error states |
| [0013](specs/0013-localisation/spec.md) | Localisation | ARB parity, plurals, locale picker |
| [0014](specs/0014-onboarding/spec.md) | Onboarding | First-run gate, ordering vs auth |
| [0015](specs/0015-first-run/spec.md) | First run | Launching unconfigured |
| [0016](specs/0016-emulator-and-rules/spec.md) | Emulator and rules | Rules tested for real |
| [0017](specs/0017-api-client/spec.md) | API client | Typed failures, retry policy |
| [0018](specs/0018-pagination/spec.md) | Pagination | Growing window, keyset paging |
| [0019](specs/0019-media/spec.md) | Image picking | Downscale, cancellation |
| [0020](specs/0020-push-notifications/spec.md) | Push notifications | Opt-in, token rotation |
| [0021](specs/0021-app-updates/spec.md) | App updates | Version floor, failing open |
| [0022](specs/0022-accessibility/spec.md) | Accessibility | Tap targets, labels, text scale |
| [0023](specs/0023-visual-regression/spec.md) | Visual regression | Goldens, platform pinning |
| [0024](specs/0024-settings-composability/spec.md) | Settings composability | Public sections, suppressible chrome |
| [0025](specs/0025-add-app-check/spec.md) | App Check | Attestation behind an interface; fails open |

### Working agreements

These are the rules that keep the codebase coherent. Breaking one is not a style
disagreement; it breaks something concrete. All of them are principles in
[the constitution](.specify/memory/constitution.md), which is where they are
stated authoritatively — `/speckit-plan` checks a design against it before code is
written.

| Rule | What breaks if you don't |
|---|---|
| **Spec first** for behaviour a maintainer will rely on (I) | The reasoning is lost, and the next person re-litigates it |
| **Every requirement names a test** (II) | Nothing — the suite fails, which is the point |
| **Never reach for a Firebase singleton** — add a provider | Every test in the suite depends on this holding |
| **No magic numbers in the UI** — use `design_tokens.dart` | A rebrand stops being one enum value |
| **No hard-coded user-visible strings** — use an ARB key | CI fails; and a locale ships half-translated |
| **Justify every lint relaxation and coverage exclusion**, in place | A bare disable is a TODO nobody finds |
| **Failure copy lives in the UI, not the repository** | A repository has no `BuildContext` to localise with |

### Conventions an agent should follow

- **Use the workflow.** Start with `/speckit-specify`; it says whether the change
  amends an existing spec or needs a new one, and how much of
  `/speckit-plan` → `/speckit-tasks` → `/speckit-implement` it owes. A spec
  written by hand in the same format is fine; skipping the Verification table is
  not, and the suite will say so.
- **Finish with `dart run tool/preflight.dart`.** It is what CI's `verify` job
  runs, in the same order.
- **Keys on every interactive widget.** `ValueKey('thing_action')`. Integration
  drivers target keys, not coordinates.
- **Tooltips on every icon-only button.** They are the accessibility label; the
  a11y suite fails without them.
- **Interfaces for anything that touches a platform channel**, with a
  `Fake…`/`Recording…` implementation beside it. That is why the suite needs no
  Firebase project.
- **Exceptions carry a `code` and an English `message`.** The code is the
  contract; the message is a developer-facing fallback.
- **Fail open on ambiguity** in anything that can lock a user out — see
  [0021](specs/0021-app-updates/spec.md).
- **Comments explain *why*, not what.** If a line looks wrong but is deliberate,
  say why it is deliberate.

## Commands

The workflow, in a Claude Code session:

```
/speckit-specify <what you want>   # amend the owning spec, or a new one + branch
/speckit-plan                      # plan.md, checked against the constitution
/speckit-tasks                     # tasks.md, tests before code, gates last
/speckit-implement                 # the code, then the spec marked Accepted
/speckit-constitution              # amend the rules
```

Everything else:

```sh
dart run tool/preflight.dart         # every CI gate, in CI's order — before "done"

flutter pub get                      # also runs gen-l10n
dart run build_runner build          # after editing Drift tables
flutter gen-l10n                     # after editing an ARB file

flutter analyze --fatal-infos --fatal-warnings
dart format lib test tool
flutter test --exclude-tags golden   # what CI runs
flutter test --coverage --exclude-tags golden && \
  dart run tool/check_coverage.dart --min 85

flutter test --tags golden                   # platform-pinned
flutter test --tags golden --update-goldens  # after an intentional change

cd test_rules && npm ci && npm test  # security rules vs the emulator

firebase emulators:start             # local backend
flutter run --dart-define=APP_ENV=dev --dart-define=USE_EMULATORS=true

flutter run                                          # dev, real backend
flutter run --dart-define=APP_ENV=staging
flutter build apk --release --dart-define=APP_ENV=prod

dart run flutter_launcher_icons       # once assets/branding/ has your art
dart run flutter_native_splash:create
```

## License

MIT. See [LICENSE](LICENSE).
