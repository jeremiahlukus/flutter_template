# Implementation Plan: 0007 · Quality gates

- **Status:** Accepted
- **Created:** 2026-08-21

> Specification: [`spec.md`](spec.md)

## Design

`tool/check_coverage.dart` parses `coverage/lcov.info` — just the `SF`/`LF`/`LH`
triples — and needs nothing but the Dart SDK (R7). Writing it in Dart rather than
as a shell pipeline means the same command works on every developer machine and
on CI.

Exclusions live in one `_excluded` list, each with a comment (R3). The current
set: build output, `firebase_options.dart`, and `database/tables.dart` — the last
because Drift's column getters are evaluated by the generator at build time and
are unreachable at runtime, so they report 0% however well the schema is tested.

CI runs `flutter analyze --fatal-infos --fatal-warnings` (R4) and rebuilds
generated code then checks `git diff` (R6).

R9 is what the whole test strategy rests on: `firebase_auth_mocks`,
`fake_cloud_firestore`, `NativeDatabase.memory()`, `InMemoryStorageRepository`,
and `setupFirebaseCoreMocks()` between them mean the suite needs no credentials
and no network.

**Current state:** 1029 Dart tests at 94.8% line coverage, plus 48 security-rules tests and 12 goldens in their own CI jobs.

### Checking the Verification tables themselves

The tables were the strongest thing in this repo and the easiest to let rot:
rename a test and the row still reads as proof.
`.specify/scripts/check_verification.py` resolves every row against the filesystem,
so a stale row fails CI.

It is strict where the format is knowable and honest where it is not. Dart and JS
test names are quoted literals, so it demands the quotes — a rename to
`…the intro (v2)` fails, where a substring check would pass it as a prefix. YAML
step names and prose citations have no such shape, so those fall back to a
substring, because a gate that produces false failures is a gate someone disables.

Rows that cite a constant or a code path rather than a test cannot be checked at
all. Rather than pretend, the count of them is pinned (`maxUncheckableRows`), so
adding one means changing a committed number on purpose. Lowering it never fails.

**It found four stale rows and two fictions on its first run**, which is the
argument for it. `0007-R2` cited a `_excluded` that had been renamed; `0015-R9`
named a test renamed the day before; `0023-R5` still said `macos-latest` after the
runner was pinned. And `0014-R5`/`R6` named two tests that **had never existed** —
the onboarding-precedence requirements had been reading as proven, in a table whose
whole purpose is to prevent exactly that. Those tests are now written.

## Amendment — 2026-12-03 · One command for the gates, and Draft dashes

Adds R17–R20.

**Preflight is data plus a runner.** `tool/preflight_plan.dart` holds the step
list and the pure helpers; `tool/preflight.dart` is process handling and output.
Same split as `coverage_report.dart` / `check_coverage.dart`, for the same
reason: the part that can be wrong is the part that is unit tested. Each step
names the CI step it mirrors, which is what lets the test compare the two lists
by name (R18) and by order (R17).

**The workflow is read with a line scan, not a YAML parser.** Adding a `yaml`
dependency for one test would break R7 in spirit — the tooling needs nothing
beyond the Dart SDK. The scan relies on the workflow's indentation, and
`the workflow parser finds the verify job` fails loudly if that ever stops
holding, rather than letting every other test pass against an empty list.

**Rejected: have CI call preflight.** One list instead of two kept in step, which
is attractive. But CI's steps are separately named so a failure says which check
failed without opening the log, and thirteen Verification rows in this spec cite
those step names. Collapsing them into one step would trade a drift problem that
a test now catches for a diagnosis problem that nothing would.

**Rejected: a git pre-push hook.** Preflight takes minutes, and a hook that slow
gets `--no-verify`. It is a command you run before saying "done", not a toll.

**The lockfile check is CI-only on purpose** (see `ciOnlySteps`). Running it on a
developer's Flutter version reports the machine, not the change.

**R20 is a checker change**, made upstream in `speckit-skills` (checker 1.4.0)
and vendored here. A Draft's `—` rows go to a separate list that is printed and
never budgeted; `--write-budgets` pins only what an `Accepted` spec leaves open.

| Principle | Result | Note |
|---|---|---|
| I. Spec before code | pass | Amends 0007, which owns the gates; no new spec number |
| II. Every requirement names its test | pass | R17–R19 name tests in `preflight_test.dart`; R20 is cited the way R11–R15 are |
| III. Four gates | pass | No gate weakened. Preflight runs a superset of the four |
| IV. The suite needs nothing | pass | The new tests read two files in the repo |
| V. Offline is the default | n/a | |
| VI. Localised, accessible, themed | n/a | No UI |
| VII. A fork must not have to edit the template | pass | A fork that adds a CI check adds one entry to `preflightSteps` |
