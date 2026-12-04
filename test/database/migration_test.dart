import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_template/src/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_database.dart';
import 'generated_migrations/schema.dart';

/// Every schema version, checked against the snapshot committed for it.
///
/// `drift_schemas/drift_schema_vN.json` is what version N looked like when it
/// shipped. The verifier builds a database at an old version, runs the app's
/// real `onUpgrade`, and compares the result with the snapshot for the current
/// one — so a migration that forgets a column, or a table edited without a
/// version bump, fails here rather than on a user's phone.
///
/// After changing `tables.dart`:
///
/// ```sh
/// # 1. bump schemaVersion and add an `if (from < n)` step to onUpgrade
/// dart run drift_dev schema dump lib/src/database/app_database.dart drift_schemas/
/// dart run drift_dev schema generate drift_schemas/ test/database/generated_migrations/
/// ```
void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('a snapshot exists for the current schema version', () {
    final db = managedDatabase();

    expect(
      GeneratedHelper.versions,
      contains(db.schemaVersion),
      reason:
          'schemaVersion was bumped without dumping its snapshot. Run the '
          'two drift_dev commands at the top of this file.',
    );
    expect(GeneratedHelper.versions.last, db.schemaVersion);
  });

  test('every past version migrates to the current schema', () async {
    final current = GeneratedHelper.versions.last;
    for (final from in GeneratedHelper.versions.where((v) => v < current)) {
      final connection = await verifier.startAt(from);
      final db = AppDatabase(connection);
      await verifier.migrateAndValidate(db, current);
      await db.close();
    }
  });

  test('a fresh install matches the committed snapshot', () async {
    // Catches a table edited with no version bump: the migration tests above
    // would still pass, because nothing was migrated.
    final connection = await verifier.startAt(2);
    final db = AppDatabase(connection);
    await verifier.migrateAndValidate(db, 2);
    await db.close();
  });

  test('upgrading from version 1 keeps existing notes, none of them '
      'tombstoned', () async {
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase.execute(
      'INSERT INTO notes (id, title, body, updated_at, pending_sync) '
      "VALUES ('n1', 'Kept', 'Body', '2026-01-01T00:00:00.000Z', 1)",
    );

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    final note = (await db.allNotes()).single;
    expect(note.title, 'Kept');
    expect(note.pendingSync, isTrue, reason: 'a queued edit survives');
    expect(note.pendingDelete, isFalse);
  });
}
