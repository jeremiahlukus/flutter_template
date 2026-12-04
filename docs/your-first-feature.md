# Your first feature, and removing the reference one

`notes` is here to be read, copied, and then deleted. This is the path through
both, in the order that keeps every gate green.

## Adding a feature

Start with `/speckit-specify <what it does>`. It will tell you this is a new
spec, allocate the number, and write the requirements; the steps below are what
`/speckit-implement` then does, and what to check it did.

| Step | Where | The rule it has to satisfy |
|---|---|---|
| 1. Domain type | `lib/src/features/<name>/<name>.dart` | Parse remote data with `is` checks, never casts. Normalise every `DateTime` to UTC. Enforce length limits here, not in Drift or the rules. |
| 2. Local table | `lib/src/database/tables.dart` | Bump `schemaVersion`, add an `onUpgrade` step, dump the snapshot — see [spec 0003](../specs/0003-local-persistence/spec.md), "Changing the schema". |
| 3. Repository | `lib/src/features/<name>/<name>_repository.dart` | Takes its Firebase and database dependencies in the constructor. Throws a typed failure with a `code`. Writes locally first; queues what the server refused, deletes included. |
| 4. Providers | `lib/src/features/<name>/<name>_providers.dart` | The repository is null while signed out. Nothing writes to a provider it watches. |
| 5. Per-user cache | `AppDatabase.claimNotesCache` and `unsyncedChangeCount` | If the table holds one user's data, clear it where the notes cache is cleared and add its queue to the unsynced count. This is the step that is silent when skipped. |
| 5b. Offline queue | `SyncQueues` in `lib/src/core/sync/` | Register a flusher next to your reconnect logic, so sign-out uploads your queue before it clears it. |
| 6. Firestore path | `firestore.rules`, `test_rules/` | A new path with no rule is denied, and a swallowed denial looks like a feature that quietly does nothing. Keep user data under `users/{uid}`, or add the path to `functions/index.js` so it is deleted with the account. |
| 7. Screens | `lib/src/features/<name>/presentation/` | Tokens for every spacing and colour, a `ValueKey` on every interactive widget, a `tooltip` on every icon button, `AsyncValueView` for loading and error. |
| 8. Strings | every file in `lib/src/l10n/arb/` | CI fails on a key missing from any locale. |
| 9. Route | `lib/src/routing/app_routes.dart`, `app_router.dart` | Add the enum value and the `GoRoute`. A public route also goes in `publicPaths`. |
| 10. Tests | `test/features/<name>/` | Construct the repository directly for repository tests; use `TestHarness` for providers and screens. Name each test in the spec's Verification table. |

Then `dart run tool/preflight.dart`.

The architecture tests will stop you if `core/` or `database/` starts importing
your feature, or if another feature starts importing `notes`. When a feature
needs something from another, pass it in from the router or the app shell — the
settings route's `featureSections` is the worked example.

## Removing `notes`

Do this once your own feature is the home screen. Every place the reference
feature is wired in:

| What | Where |
|---|---|
| Home route | `AppRoute.home` in `app_routes.dart` — point it at your route. Everything outside the feature navigates to `home`, not to `notes`. |
| Routes | The `notes` and `noteEditor` values in `AppRoute`, and their `GoRoute`s in `app_router.dart`. |
| App shell | `notesCacheOwnerProvider` and `reconnectSyncProvider` in `app.dart`. Keep the pattern for your own cache; drop the notes-specific providers. |
| Settings | `featureSections: [NotesSyncSettings()]` on the settings route in `app_router.dart`. The section itself lives in the notes feature and goes with it. |
| Database | The `Notes` table, its queries in `app_database.dart`, and a new schema version that drops the table. If your app has shipped, that is a migration, not a deletion. |
| Rules | The `notes` match in `firestore.rules` and its cases in `test_rules/`. |
| Strings | The note-related keys in every ARB file. |
| Tests | `test/features/notes/`, the notes cases in `test/database/`, and `notesProvider` in `TestHarness.settleProviders`. |
| Specs | Mark [0002](../specs/0002-notes-sync/spec.md) and [0018](../specs/0018-pagination/spec.md) superseded rather than deleting them: their requirements are the checklist for whatever replaces them. |
| The feature | `lib/src/features/notes/`. Last, so the analyzer lists anything missed. |

`core/paging/` stays; it has no dependency on notes.
