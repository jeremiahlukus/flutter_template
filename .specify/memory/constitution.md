<!--
Sync Impact Report
Version change: 1.0.0 → 1.1.0
Bump rationale: MINOR. Three principles materially narrowed or widened, and the
  workflow section rewritten around how changes are actually made.
  - II widened: a `—` in a Draft spec is work in progress, listed by the checker
    and not counted; it becomes a budgeted gap when the spec is Accepted. Before
    this, every `—` failed CI, so the "honest `—`" the principle asks for could
    not be pushed.
  - III widened: `dart run tool/preflight.dart` is named as the single command
    that runs the gates, kept equal to CI by test (0007-R17..R19). The four
    gates themselves are unchanged.
  - IV narrowed to match what is enforced: `dart:io` is no longer listed as
    banned from lib/. CI stopped banning it deliberately (it compiles for web
    and throws at runtime; the ban broke forks and its remedy was
    unsatisfiable), and this file had not followed. Also corrected: Firebase
    singletons sit behind providers, most but not all of them in
    firebase_providers.dart.
  - Development Workflow: amend-or-new is decided before a number is allocated;
    a small amendment may skip plan.md and tasks.md; tasks.md is git-ignored
    working state; /speckit-implement closes a spec out. The before_specify hook
    is gone — the skill calls the allocator directly.
Modified principles: II, III, IV (titles unchanged).
Templates/docs requiring sync: checked and updated in the same change —
  CLAUDE.md (the one rule, commands, done-checklist), README.md (start-here
  note, spec count, the loop), specs/README.md (the loop, anatomy),
  .specify/README.md (rewritten: skills now come from the speckit plugin),
  task.md (working agreements, commands), .specify/templates/plan-template.md
  and tasks-template.md (replaced with the house format; the stock ones said
  tests were optional, which contradicted II). CI: no change needed — III's
  gate set is the same.
Prior history:

Version change: — → 1.0.0
Bump rationale: MAJOR/initial. First constitution for this repo. Ratifies rules
  that already governed the codebase in CLAUDE.md and README.md; nothing here is
  a new constraint, so no code or spec had to change to comply.
Modified principles: none (initial adoption).
Templates/docs requiring sync: checked CLAUDE.md (now cites principles by
  number), README.md (spec-driven section rewritten for the spec-kit layout),
  specs/README.md (loop rewritten around the five commands),
  .specify/templates/*.md (plan-template's Constitution Check now names these
  principles). All updated in the same change.
Prior history: none.
-->

# Flutter Template Constitution

The rules a maintainer of this template can rely on. Everything here was already
true — it lived in `CLAUDE.md` and `README.md` as prose. Writing it down as a
constitution means `/speckit-plan` can check a design against it before any code
is written, instead of a reviewer catching it afterwards.

## Core Principles

### I. Spec Before Code (NON-NEGOTIABLE)

Behaviour a maintainer will rely on is specified before it is built. A change to
observable behaviour updates its spec in the same commit.

Every spec lives in `specs/<NNNN>-<slug>/` and carries numbered requirements
(`0002-R5`), so a requirement can be cited from a commit, a test name, or a code
comment and still be findable years later. Requirement IDs are permanent: renumber
nothing, retire a requirement by marking it superseded.

**Rationale:** the template's value is that its behaviour is written down. Code
without a spec is a feature nobody can safely change.

### II. Every Requirement Names Its Test (NON-NEGOTIABLE)

Each spec has a **Verification** table mapping every requirement ID to a real,
named test. A requirement with `—` in the Test column is unproven.

What that means depends on the spec's status. In a `Draft` spec a `—` is work in
progress — the test is about to be written — and the checker lists it without
failing, so a spec can be reviewed before its tests exist. In an `Accepted` spec
the feature has shipped, so a `—` is a gap: it must say why and what would close
it, it counts against the budget in `.specify/verification.json`, and it is a bug
in either the spec or the suite.

A test named in a Verification table must exist and must actually exercise the
requirement. Renaming a test means updating the table in the same commit.

**Rationale:** this is the only mechanism that stops a spec drifting into
aspiration. It has repeatedly caught requirements that read as satisfied and were
not — see `0016`, where the rules for push tokens and the update gate were
written, believed, and denying every write in production.

### III. Four Gates, All Passing

No change is done until all four pass:

1. `flutter analyze --fatal-infos --fatal-warnings` — zero issues, infos included
2. `flutter test --exclude-tags golden`
3. Coverage ≥ 85% (`dart run tool/check_coverage.dart --min 85`)
4. `cd test_rules && npm test` — if any `*.rules` file changed

Goldens (`flutter test --tags golden`) are platform-pinned to macOS and run as
their own job.

**`dart run tool/preflight.dart` runs all of them**, plus the cheaper checks CI
makes before them (formatting, generated code, translations, web compatibility,
the Verification tables), in CI's order. Run that rather than retyping the list:
`test/tool/preflight_test.dart` fails when it and the CI workflow disagree, and
nothing checks the copy in your head.

A gate is never weakened to make a change pass. Every lint relaxation and coverage
exclusion is justified in place, next to the code it applies to.

### IV. The Test Suite Needs Nothing (NON-NEGOTIABLE)

`flutter test` passes on a fresh clone with no Firebase project, no network, and
no emulator.

Every Firebase SDK singleton sits behind a provider — most in
`lib/src/core/providers/firebase_providers.dart`, the rest in their own
feature's provider file. Anything touching a platform channel sits behind an
interface with a fake beside it. Nothing in `lib/` may import a library that
cannot compile for web (`dart:ffi`, `dart:mirrors`, `package:drift/native.dart`)
— that breaks the web build silently, and `flutter analyze` says nothing about
it. `dart:io` is not on that list: it compiles for web and throws at runtime, so
whether it is safe is the web build's question, not a blanket ban's.

**Rationale:** a template whose tests need credentials is a template nobody runs
the tests for.

### V. Offline Is The Default, Not A Mode

Firestore is the source of truth; **Drift is what the UI reads**. A write succeeds
locally and syncs later. Push happens before pull so a fresh local write is not
clobbered by a stale remote one.

A failed sync must be visible to the user. Silently swallowing it and reporting
success is the specific failure this principle exists to prevent.

### VI. Localised, Accessible, Themed — By Construction

- No hard-coded user-visible strings. Every string lives in **every** ARB file.
- No inline colours, spacing, radii, or durations — use `lib/src/app/theme/`.
- Every interactive widget carries a `ValueKey`; every icon-only button carries a
  `tooltip`, which is its accessibility label.
- Repositories throw typed failures with a `code`; the UI maps the code to
  localised copy, never the message.

These are enforced by tests in `test/a11y/` and `test/l10n/`, not by review.

### VII. A Fork Must Not Have To Edit The Template

Anything a fork will reasonably want to change is a seam: a public widget, an
overridable provider, a named constant, a documented parameter. If adapting the
template means editing one of its files, that fork stops receiving upstream fixes
the first time it does so.

**Rationale:** learned from `0024` — private settings sections and welded-in
chrome left a real fork no option but to edit the file and own the conflict
forever.

## Development Workflow

Specs are produced with the spec-kit commands, which come from the
[speckit](https://github.com/jeremiahlukus/speckit-skills) plugin:

| Command | Produces |
|---|---|
| `/speckit-specify` | new requirements — in the spec that owns the area, or in a new `specs/<NNNN>-<slug>/spec.md` |
| `/speckit-plan` | `plan.md`, or a dated amendment section appended to it |
| `/speckit-tasks` | `tasks.md` |
| `/speckit-implement` | the code and its tests; then the spec closed out |
| `/speckit-constitution` | amendments to this file |

**Amend or new is decided first.** A change to an area a spec already owns goes
into that spec, under the next free requirement ID. Only a change no spec owns
gets a new spec, and only then is a branch created and the next four-digit number
allocated — by the script, never by eye.

**The loop is as long as the change.** How much of it a change owes:

| Change | Path |
|---|---|
| A requirement or two, no design decision | `/speckit-specify` → `/speckit-implement`. The new `—` rows are the task list. |
| A design decision is being made | add `/speckit-plan` and `/speckit-tasks` |
| No spec owns the area | the full loop, with a new number |

Principles I and II hold at every size: the requirement is written before the
code, and it names its test before the change is done. What scales is the
paperwork around them. `plan.md` records decisions and `tasks.md` is working
state — git-ignored, gone once the change merges — so a change with no decision
and three steps owes neither.

**`/speckit-implement` closes the spec out**: once the gates pass it marks a
`Draft` spec `Accepted` and updates the index in `specs/README.md`. A spec left
at `Draft` after its feature shipped is exempt from the unproven budget forever,
which is the one way the Draft allowance in Principle II can be abused.

**Auto-commit is off.** Every entry under `auto_commit` in
`.specify/extensions/git/git-config.yml` is `false`. Commits and pushes need
explicit approval, every time. The hooks may create a branch; they may not write
history on your behalf.

## Governance

This constitution supersedes prose guidance elsewhere in the repo. Where they
disagree, this file wins and the other document is wrong and should be fixed.

**Amendments** go through `/speckit-constitution`, which requires a semantic
version bump, a Sync Impact Report prepended to this file, and a propagation check
across the templates, `README.md`, `CLAUDE.md`, and `specs/README.md`.

**Agent context files** (`CLAUDE.md`, `AGENTS.md`) cite principles by number and
do not restate them. A rule written in two places drifts in one of them.

**Version**: 1.1.0 | **Ratified**: 2026-08-26 | **Last Amended**: 2026-12-03
