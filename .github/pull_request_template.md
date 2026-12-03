## What changed

<!-- One or two sentences. What does this do, and why now? -->

## Spec

<!--
Behaviour a maintainer will rely on needs a numbered requirement in specs/.
Most changes amend the spec that already owns the area; only a change no spec
owns gets a new one. Link it, or say why this change does not need one (a
refactor, a typo, a bump).
-->

- Spec: `specs/NNNN-slug/spec.md` — amended / new. Requirements: `NNNN-R…`
- [ ] The spec's Verification table names the tests added here, by exact name
- [ ] A new spec is `Accepted`, not still `Draft`, and is in the `specs/README.md` index

## Checks

- [ ] `dart run tool/preflight.dart` passes — format, generated code,
      translations, web compatibility, Verification tables, analyze, tests,
      coverage; and the rules suite if a `.rules` file changed
- [ ] Anything preflight reformatted or regenerated is committed
- [ ] New user-visible strings added to **every** ARB file
- [ ] Visual change? `dart run tool/preflight.dart --goldens` (macOS)

## Anything reviewers should look at closely

<!-- A trade-off you took, a case you are unsure about, a thing you left out. -->
