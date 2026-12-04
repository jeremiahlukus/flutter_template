# `test_rules` — security-rules tests

Tests `firestore.rules` and `storage.rules` against the real Firebase emulator
suite. A separate Node package because security rules **cannot** be tested in
Dart: `fake_cloud_firestore` supports neither custom functions nor
`request.resource`. → [spec 0016](../specs/0016-emulator-and-rules/spec.md)

It also runs the Cloud Function in [`functions/`](../functions/index.js) in
the Functions emulator: `delete_user_data.test.js` deletes an account through
the Auth emulator and checks the user's documents and files go with it.
→ [0001-R11](../specs/0001-authentication/spec.md)

```sh
(cd ../functions && npm ci)   # the Functions emulator loads the real function
npm ci && npm test            # needs JDK 21+ (firebase-tools 15)
```

`@firebase/rules-unit-testing` and `firebase` must move together: v5 of the
testing library declares a `firebase@^12` peer, so bumping either alone fails
`npm ci` with `ERESOLVE`. Dependabot opens them as separate PRs and cannot know
that — see #61.

`flutter test` never sees this package, and CI runs it as its own job.

## If `npm ci` dies with "Exit handler never called"

That is npm crashing after every download failed, and the real error is in the
log it names: `UNABLE_TO_GET_ISSUER_CERT_LOCALLY`. It means something on the
network is re-signing TLS — a corporate proxy, usually — with a root certificate
your operating system trusts and Node does not. It only bites when a package is
not already in npm's cache, which is why it tends to appear right after a
dependency bump and looks like the bump's fault.

```sh
NODE_OPTIONS=--use-system-ca npm ci     # Node 22.15+: trust the OS certificate store
```

Do not reach for `strict-ssl=false`. That turns certificate checking off for
every package you install; this turns it on correctly.

## Why `overrides` exists

`package.json` pins three transitive dependencies. Do not remove them without
re-checking `npm audit`, because npm's own suggested remedy is worse than the
problem it solves.

| Override | Reason |
|---|---|
| `re2: ^1.26.1` | Three moderate advisories (out-of-bounds heap read, uncatchable process abort) against `<= 1.26.0`. It arrives as an **optional** transitive dep of `superstatic`, so `npm update` will not move it — an override is the only lever. |
| `uuid: ^11.1.1` | Missing buffer bounds check in v3/v5/v6. `gaxios` nests `uuid@9.0.1`, below the patched floor. |
| `@opentelemetry/core: ^2.8.0` | Unbounded memory allocation in W3C Baggage propagation, against `< 2.8.0`. Reached via `@google-cloud/pubsub`. |

All three come in under `firebase-tools`, and the fix npm proposes for every one
of them is **downgrading `firebase-tools` to 14.23.0** — a major downgrade that
would take the emulator back below the JDK 21 line and undo the bump in #62. The
overrides get to zero advisories while keeping `firebase-tools` current, which is
why they are here rather than an `npm audit fix`.

Bumping `re2` also moves the `node-gyp` chain it builds through (`abbrev`,
`nopt`, `proc-log`, `undici`, `which`). That is expected, not drift.

Re-check with `npm audit` after any `firebase-tools` bump: when upstream carries
patched versions itself, these overrides become dead weight and should go.

Last re-checked after the bump to `firebase-tools` 15.31.0. `npm audit fix`
(without `--force`) took the count from 44 to 18, and all three overrides are
still needed. The 18 that remain are `@grpc/grpc-js`, `glob`, `minimatch` and
`tar`, reached through `firebase` and `firebase-tools`, and every one of them is
"fixable" only with `--force` — which downgrades `firebase` to 9.14.0 and breaks
the `firebase@^12` peer described above. They wait on upstream. This package is
a test harness that talks to a local emulator and ships nowhere, which is why
that is acceptable rather than urgent.
