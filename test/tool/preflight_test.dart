// Preflight is the local copy of CI's `verify` job, and a copy is only worth
// having while it is the same. These tests read the workflow itself, so adding
// a check to CI fails the suite until preflight runs it too — or says, in
// writing, why it cannot (0007-R17, R18, R19).
@Tags(['architecture'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/preflight_plan.dart';

void main() {
  final workflow = File('.github/workflows/ci.yaml').readAsLinesSync();
  final ciSteps = namedSteps(workflow, job: 'verify');

  test('the workflow parser finds the verify job', () {
    // Every test below passes by vacuity against an empty list.
    expect(ciSteps, contains('Analyze'));
    expect(ciSteps, isNot(contains('Compare goldens')));
  });

  test('every CI verify check is mirrored by preflight or excused', () {
    final mirrored = preflightSteps.map((s) => s.mirrors).toSet();
    final unaccounted = ciSteps
        .where((s) => !mirrored.contains(s) && !ciOnlySteps.containsKey(s))
        .toList();

    expect(
      unaccounted,
      isEmpty,
      reason:
          'CI runs these and `dart run tool/preflight.dart` does not, so a '
          'change can pass locally and fail on push. Add a step to '
          'preflightSteps, or an entry in ciOnlySteps saying why it cannot '
          'run locally:\n${unaccounted.join('\n')}',
    );
  });

  test('preflight runs its checks in the order CI does', () {
    final mirrored = preflightSteps.map((s) => s.mirrors).toList();
    final inCiOrder = ciSteps.where(mirrored.contains).toList();
    expect(mirrored, inCiOrder);
  });

  test('nothing preflight claims to mirror has gone from CI', () {
    final known = ciSteps.toSet();
    final stale = [
      ...preflightSteps.map((s) => s.mirrors),
      ...ciOnlySteps.keys,
    ].where((s) => !known.contains(s)).toList();
    expect(
      stale,
      isEmpty,
      reason: 'Renamed or removed in ci.yaml: ${stale.join(', ')}',
    );
  });

  test('every CI-only step says why', () {
    expect(
      ciOnlySteps.values.where((reason) => reason.trim().length < 20),
      isEmpty,
    );
  });

  test('the coverage floor matches the one CI enforces', () {
    expect(workflowEnv(workflow, 'COVERAGE_MINIMUM'), '$coverageMinimum');
    final coverage = preflightSteps.singleWhere(
      (s) => s.mirrors == 'Enforce coverage threshold',
    );
    expect(coverage.commands.single, contains('--min $coverageMinimum'));
  });

  group('isNativeOnlyImport', () {
    test('flags the libraries that cannot compile for web', () {
      expect(isNativeOnlyImport("import 'dart:ffi';"), isTrue);
      expect(isNativeOnlyImport("import 'dart:mirrors';"), isTrue);
      expect(isNativeOnlyImport("import 'package:drift/native.dart';"), isTrue);
    });

    test('leaves dart:io alone, as CI does', () {
      expect(isNativeOnlyImport("import 'dart:io';"), isFalse);
    });

    test('ignores a mention that is not an import', () {
      expect(isNativeOnlyImport("// import 'dart:ffi';"), isFalse);
      expect(isNativeOnlyImport("import 'package:drift/drift.dart';"), isFalse);
    });
  });

  group('hasUntranslatedMessages', () {
    test('an empty report is clean', () {
      expect(hasUntranslatedMessages(''), isFalse);
      expect(hasUntranslatedMessages('{}'), isFalse);
      expect(hasUntranslatedMessages('{ }\n'), isFalse);
    });

    test('any entry is a failure', () {
      expect(hasUntranslatedMessages('{"es": ["appTitle"]}'), isTrue);
    });
  });

  group('touchesRules', () {
    test('a rules file or its suite triggers the rules gate', () {
      expect(touchesRules(['lib/a.dart', 'firestore.rules']), isTrue);
      expect(touchesRules(['test_rules/storage.rules.test.js']), isTrue);
    });

    test('so does a Cloud Function or the emulator configuration', () {
      expect(touchesRules(['functions/index.js']), isTrue);
      expect(touchesRules(['firebase.json']), isTrue);
    });

    test('nothing else does', () {
      expect(touchesRules(['lib/a.dart', 'specs/README.md']), isFalse);
      expect(touchesRules(const []), isFalse);
    });
  });

  group('namedSteps', () {
    const sample = [
      'jobs:',
      '  first:',
      '    steps:',
      '      - uses: actions/checkout@v7',
      '      - name: One',
      '        run: echo',
      '      - name: Two',
      '  second:',
      '    steps:',
      '      - name: Three',
    ];

    test('returns only the named steps of the job asked for', () {
      expect(namedSteps(sample, job: 'first'), ['One', 'Two']);
      expect(namedSteps(sample, job: 'second'), ['Three']);
    });

    test('an unknown job has no steps', () {
      expect(namedSteps(sample, job: 'third'), isEmpty);
    });
  });

  test('workflowEnv returns null for a variable that is not set', () {
    expect(workflowEnv(workflow, 'NO_SUCH_VARIABLE'), isNull);
  });
}
