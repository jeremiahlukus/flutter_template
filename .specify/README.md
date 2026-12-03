# `.specify/` — spec-driven development configuration

This repo drives spec-driven development with the
[speckit](https://github.com/jeremiahlukus/speckit-skills) plugin —
[spec-kit](https://github.com/github/spec-kit)'s lean loop, adapted. See
[`specs/README.md`](../specs/README.md) for how to use the commands and
[`memory/constitution.md`](memory/constitution.md) for the rules they check
against.

## Where the commands come from

`/speckit-specify`, `/speckit-plan`, `/speckit-tasks`, `/speckit-implement` and
`/speckit-constitution` are **not in this repo**. They are skills in the
`speckit` plugin, which [`.claude/settings.json`](../.claude/settings.json)
registers and enables, so Claude Code offers to install it the first time you
open the repo. To do it by hand:

```
/plugin marketplace add jeremiahlukus/speckit-skills
/plugin install speckit@speckit-skills
```

There used to be a second copy of every skill under `.claude/skills/`. The two
drifted — the plugin gained the Verification checker in its gate list and lost
its hook boilerplate; the copies here did neither — and the copies were the ones
that ran. One source now. What is specific to this repo (the gates, the traps,
the principles) the skills read from the constitution and `CLAUDE.md`.

## What is here

| Path | What it is |
|---|---|
| `memory/constitution.md` | The project's non-negotiable rules. Written for this repo; `/speckit-plan` checks designs against it. |
| `templates/` | The artifact templates, in this repo's house format: numbered requirement IDs, a Verification table, a per-principle constitution check. |
| `scripts/check_verification.py` | Resolves every Verification row against the filesystem. Vendored from the plugin, because CI needs it in-repo. |
| `verification.json` | The checker's config, its budgets, and the version of the vendored copy. |
| `extensions/git/` | The number allocator and branch creation, called directly by `/speckit-specify` for a **new** spec. MIT, from `github/spec-kit`; numbering switched to this repo's four-digit sequence. Auto-commit is off. |

`feature.json` is written at runtime by `/speckit-specify` to record which spec
the loop is pointed at — a new one, or an existing one being amended. It is
gitignored; it is per-checkout state, not shared config.

## Keeping the vendored files current

`templates/`, `scripts/check_verification.py` and `extensions/git/` are copies of
the plugin's assets. `/speckit-init`, run in a repo that already has a
`.specify/`, compares checker versions and offers to refresh them without
touching the constitution or the budgets.

## Not here, on purpose

- **Skills, presets, a hook registry.** The plugin's skills call the allocator
  script directly, so nothing reads `extensions.yml` and there is nothing to
  register.
- **spec-kit's own shell helpers** (`scripts/bash/`). Nothing called them.
- **Generated install state** — no `.registry`, no `integrations/*.manifest.json`.

## Attribution

The git extension and the shape of the templates come from
[github/spec-kit](https://github.com/github/spec-kit), which is MIT licensed:

```
MIT License

Copyright (c) GitHub, Inc.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

Local changes to it, all of them noted where they apply:

- Branch and spec numbering is **sequential four-digit** (`0025-dark-mode`), not a
  tracker ID, so it continues this repo's existing `specs/NNNN-slug/` sequence.
- `templates/*.md` are this repo's house format, not the stock spec-kit ones.
- Only the git extension's scripts are kept. No hooks, no auto-commit.
