# 0007 · Quality gates

- **Status:** Accepted
- **Created:** 2026-08-21

## Context

A template's tests are its most valuable and most fragile asset. Fragile because
the moment the gate can be satisfied without actually testing anything, it stops
being a gate. Two specific ways that happens:

1. **Generated code inflates the number.** Drift's `.g.dart` output is thousands
   of well-covered lines that say nothing about your code.
2. **`flutter analyze` passes with warnings.** By default, `info`-level issues do
   not fail CI, so lint debt accumulates silently.

## Requirements

| ID | Requirement |
|---|---|
| 0007-R1 | Line coverage MUST be at least 85%, enforced in CI. |
| 0007-R2 | The coverage total MUST exclude generated code and the placeholder Firebase config. |
| 0007-R3 | Every coverage exclusion MUST carry a written justification. |
| 0007-R4 | `flutter analyze` MUST fail CI on any issue, including `info`. |
| 0007-R5 | Formatting MUST be enforced. |
| 0007-R6 | Stale generated code MUST fail CI. |
| 0007-R7 | The coverage tool MUST need no dependency beyond the Dart SDK. |
| 0007-R8 | The gate MUST report the least-covered files on failure. |
| 0007-R9 | The suite MUST run with no Firebase project and no network. |
| 0007-R10 | The Flutter version MUST be pinned in CI. |
| 0007-R11 | Every requirement MUST have a Verification row, and every row a requirement. |
| 0007-R12 | A test named in a Verification row MUST exist, by that exact name. |
| 0007-R13 | Every repo path named in a Verification row MUST exist. |
| 0007-R14 | An `Accepted` spec MUST explain every unproven requirement, not just leave `—`. |
| 0007-R15 | The counts of unresolved paths, stale test names, and unverifiable rows MUST NOT grow silently. |
| 0007-R16 | The committed `pubspec.lock` MUST be what the pinned Flutter version resolves. |
| 0007-R17 | One local command MUST run the checks of the CI `verify` job, in CI's order. |
| 0007-R18 | A check added to the CI `verify` job MUST fail the suite until the local command runs it or records why it cannot. |
| 0007-R19 | The local command's coverage floor MUST be the one CI enforces. |
| 0007-R20 | A `—` in a `Draft` spec MUST be reported without failing the gate, and MUST count against the budget once the spec is `Accepted`. |
| 0007-R21 | No file in `lib/`, `test/` or `tool/` MAY import the Flutter SDK's deprecated `package:flutter/material.dart` or `package:flutter/cupertino.dart`; Material and Cupertino MUST come from `material_ui` and `cupertino_ui`. |
| 0007-R22 | The compatibility bridge for a dependency still built on the SDK's Material MUST be used in exactly one file, and that file MUST carry the only suppression it needs. |

## Non-goals

- **Branch coverage.** `flutter test --coverage` emits line coverage only.
- **Mutation testing.** Genuinely the next thing worth adding; out of scope here.
- **A coverage badge.** Wire up Codecov per-app if you want one.
- **Counting the rules and golden suites towards the coverage floor.** They run in
  separate jobs against separate runtimes; folding them in would make the number
  less meaningful, not more.

## Verification

| ID | Test |
|---|---|
| 0007-R1 | `.github/workflows/ci.yaml` › `Enforce coverage threshold` |
| 0007-R2 | `test/tool/coverage_report_test.dart` › `exclusions` › `an excluded file does not affect the total` |
| 0007-R3 | `test/tool/coverage_exclusions_test.dart` › `every coverage exclusion carries a written justification` |
| 0007-R4 | `.github/workflows/ci.yaml` › `Analyze` |
| 0007-R5 | `.github/workflows/ci.yaml` › `Verify formatting` |
| 0007-R6 | `.github/workflows/ci.yaml` › `Verify generated code is up to date` |
| 0007-R7 | `test/architecture/architecture_test.dart` › `the coverage tool needs nothing beyond the Dart SDK` |
| 0007-R8 | `test/tool/coverage_report_test.dart` › `worstThan names only the files under the threshold` |
| 0007-R9 | `test/architecture/architecture_test.dart` › `every Firebase singleton is reached only through a provider` |
| 0007-R10 | `.github/workflows/ci.yaml` › `env.FLUTTER_VERSION` |
| 0007-R11 | `.github/workflows/ci.yaml` › `Verify every requirement names a real test` (structural check: requirement ↔ row parity) |
| 0007-R12 | `…` › `Verify every requirement names a real test` (name resolution, strict for code files) |
| 0007-R13 | `…` › `Verify every requirement names a real test` (path existence) |
| 0007-R14 | `…` › `Verify every requirement names a real test` (an Accepted spec must explain a `—`) |
| 0007-R15 | `…` › `Verify every requirement names a real test` (budgets in `.specify/verification.json` are ratchets) |
| 0007-R16 | `.github/workflows/ci.yaml` › `Verify pubspec.lock is reproducible` |
| 0007-R17 | `test/tool/preflight_test.dart` › `preflight runs its checks in the order CI does` |
| 0007-R18 | `…` › `every CI verify check is mirrored by preflight or excused` |
| 0007-R19 | `…` › `the coverage floor matches the one CI enforces` |
| 0007-R20 | `.github/workflows/ci.yaml` › `Verify every requirement names a real test` (a Draft spec's `—` is listed, not budgeted) |
| 0007-R21 | `test/architecture/architecture_test.dart` › `Material comes from material_ui` › `nothing imports the SDK's deprecated Material or Cupertino` |
| 0007-R22 | `…` › `Material comes from material_ui` › `the Material compatibility bridge is used in exactly one file` |

### Dependabot and SDK-pinned packages

The Flutter SDK pins some transitive versions *exactly*, and Dependabot does not
model that — so it opens PRs that can never resolve. Three arrived on the first
day: `intl` (pinned by `flutter_localizations`), and `build_runner` / `drift_dev`
(both blocked by the `analyzer` ceiling that `flutter_test`'s pinned `meta`
imposes).

`intl` is ignored in `.github/dependabot.yml`, since that one can only change
when the SDK does. The analyzer-coupled tooling stays enabled — those bumps do
become valid once Flutter updates — with a comment pointing the next reader at
the `Install dependencies` step, because a red PR there is almost never the
code's fault.

Also worth knowing: the codegen-freshness check diffs **only** the generated
paths, not the whole repo. A repo-wide diff reports an incidentally-touched file
as "generated files are stale", which sends the reader somewhere useless.

That scoping left a real gap, which 0007-R16 closes. Dependabot generates
`pubspec.lock` with *its own* SDK, not the one `FLUTTER_VERSION` pins, and when
the two disagree the lock it commits describes a toolchain nobody runs. This
happened: the lock carried `intl` 0.20.3, `meta` 1.19.0, `matcher` 0.12.20 and
`test_api` 0.7.12 while the then-pinned Flutter 3.44.0 resolved every one of them
lower. Nothing failed. `flutter pub get` simply downgraded whatever the SDK caps
and carried on, so a clean checkout never matched the committed lock — on any
machine, including the runner.

It is worth a gate rather than vigilance because `pub get` honours the lockfile:
it re-resolves a package only when the locked version cannot satisfy
`pubspec.yaml` under the current SDK. A lock that moves during CI has therefore
already proven it was built against a different toolchain, which makes the check
precise rather than merely noisy. The cure is the same either way — regenerate on
the pinned version and commit — and the bump that surfaced this (Flutter 3.47.2)
also happened to realign the two.

### One command, because the list had drifted

R17–R19 exist because "the four gates" had become six lists — the constitution,
`CLAUDE.md`, `task.md`, two skills and the workflow — and no two agreed. CI's
`verify` job runs eight checks; the lists people ran from named four. The
formatting check, the codegen-freshness check and the Verification checker were
all things a change could fail on push after passing every documented gate
locally.

`dart run tool/preflight.dart` is the one list. It is kept honest the same way
the Verification tables are: `test/tool/preflight_test.dart` reads the workflow,
so a step added to CI fails the suite until preflight mirrors it or
`ciOnlySteps` says why it cannot. Four steps are excused that way today — two are
runner setup, one uploads an artefact, and the lockfile check is only meaningful
on the Flutter version CI pins.

Preflight *fixes* formatting and stale generated code rather than reporting
them, and lists what it changed. CI still only checks. A local tool that tells
you to run the formatter, when it could have run it, is the kind of friction
that gets a tool skipped.

### A Draft's `—` is not a gap yet

R14 and R15 between them made the documented flow impossible: write the spec,
write an honest `—` for each requirement, push it for review. Every `—` counted
against a budget of zero, so the first push failed CI, and the only way through
was to raise a global number by hand and remember to lower it again.

R20 separates the two things a `—` can mean. In a `Draft` spec it is the failing
half of red-green — the test is about to exist — so it is listed and not
counted. In an `Accepted` spec the feature has shipped, so it is a real gap: it
needs a reason (R14) and it counts (R15). The exemption has one obvious hole,
which is a spec left at `Draft` after its feature shipped; the checker prints
every pending row on every run for that reason, and `/speckit-implement` flips
the status as its closing step.

### Every name in a row, not only the last

R12 says a named test must exist, and until checker 1.5.0 that was enforced for
one name per row: the one after the last `›`. A row citing `a` / `b` proved
nothing about `a`. The check for the rest was written in a downstream app's
vendored copy and upstreamed as speckit-skills 1.6.0, which is what is vendored
here now.

It found one row in this repo — [0019-R9](../0019-media/spec.md) put a class
name in backticks after a `›`, which reads as a test name — and, downstream, a
row in an `Accepted` spec naming a test group that had never existed. That one
had survived two checker versions because it was not the last name in its row.

### The pin moved to 3.50.1, and Material moved out of the SDK

R10's pin went from 3.47.2 to 3.50.1 (Dart 3.14) on 2026-12-12. It had been held
back deliberately. Flutter 3.50 deprecates `package:flutter/material.dart` and
`package:flutter/cupertino.dart` in favour of the `material_ui` and
`cupertino_ui` packages, and R4 makes a deprecation fatal, so the untouched
template failed analyze on 45 imports the day the SDK moved.

The import swap alone is not the migration, which is why R21 and R22 exist.
`material_ui` is a second copy of Material, not a re-export: its `Theme`,
`MaterialApp` and `MaterialLocalizations` are different types from the SDK's.
Two things follow.

- The delegates `flutter gen-l10n` writes into
  `AppLocalizations.localizationsDelegates` localise the SDK's copy. An app on
  `material_ui` that keeps using them has no Material strings in any locale but
  English — 12 tests failed on exactly that. The app passes
  `AppLocales.delegates` instead. → [0013-R14](../0013-localisation/spec.md)
- A dependency still on the SDK's copy cannot see the app's theme or locale at
  all. `firebase_ui_auth` 4.0.0, the latest, is one. `material_ui` ships
  `MaterialUiCompatibilityBridge` for this and marks it `@Deprecated` to say it
  is temporary, so using it is itself an `info` — fatal under R4.

R22 is the answer to that last point. The bridge is used once, in
`FirebaseUiHost`, with one `ignore: deprecated_member_use` justified in place,
and the architecture test fails if a second file reaches for it. The
alternatives were worse: holding the pin behind stable indefinitely, or
replacing `firebase_ui_auth` with a hand-rolled form, which
[0001](../0001-authentication/spec.md) lists as a non-goal. When
`firebase_ui_auth` adopts `material_ui`, delete the wrapper and mark R22
superseded.

The goldens did not change. On the pinned `macos-15` image, 3.50.1 with
`material_ui` renders all twelve byte-for-byte as 3.47.2 did. They were
regenerated once during this change, on a developer machine running a newer
macOS, where every one differs by four anti-aliased pixels — and the goldens job
rejected them. That is [0023-R5](../0023-visual-regression/spec.md) working: a
golden regenerated anywhere but the pinned image is a golden for that machine.

## Open questions

- ~~The gate itself has no tests.~~ **Resolved:** the parser and threshold logic
  live in `tool/coverage_report.dart` with 28 tests, including truncated reports
  and the exactly-at-threshold case.
- Coverage fell from 97.9% to 93.9% as the platform-bound features landed
  (`image_picker`, `firebase_messaging`, emulator redirection). Those lines reach
  a platform channel and cannot execute in `flutter test`; the interfaces in
  front of them are fully covered.
