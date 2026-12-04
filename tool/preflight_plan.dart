/// What `dart run tool/preflight.dart` runs, and how that is kept equal to the
/// `verify` job in `.github/workflows/ci.yaml`.
///
/// This file is data and pure functions so it can be unit tested;
/// `preflight.dart` is only process handling and output. The test that matters
/// is `test/tool/preflight_test.dart`, which reads the workflow and fails when
/// CI gains a check that is neither mirrored here nor listed in [ciOnlySteps].
library;

/// The coverage floor. Must equal `COVERAGE_MINIMUM` in the workflow.
const coverageMinimum = 85;

/// One check, named for the CI step it stands in for.
class PreflightStep {
  const new({
    required this.name,
    required this.mirrors,
    this.commands = const [],
    this.builtin,
  });

  /// What the developer sees.
  final String name;

  /// The `name:` of the step in the CI `verify` job this is the local copy of.
  final String mirrors;

  /// Shell commands, run in order, stopping at the first failure.
  final List<String> commands;

  /// A check implemented in `preflight.dart` rather than as a command, because
  /// CI's version is a shell one-liner that is not portable.
  final String? builtin;
}

/// In CI's order. The order is asserted, because CI's is deliberate: the cheap
/// checks run first so a stale spec is reported before a slow analyze.
const preflightSteps = <PreflightStep>[
  PreflightStep(
    name: 'Format',
    mirrors: 'Verify formatting',
    // CI only checks. Locally there is nothing to gain from being told to run
    // the formatter by a tool that could have run it.
    commands: ['dart format lib test tool'],
  ),
  PreflightStep(
    name: 'Regenerate code',
    mirrors: 'Verify generated code is up to date',
    // Same reasoning: regenerate, then report what changed so it gets committed.
    commands: ['dart run build_runner build', 'flutter gen-l10n'],
  ),
  PreflightStep(
    name: 'Translations',
    mirrors: 'Verify every message is translated',
    builtin: 'translations',
  ),
  PreflightStep(
    name: 'Web compatibility',
    mirrors: 'Verify lib/ stays web-compatible',
    builtin: 'web',
  ),
  PreflightStep(
    name: 'Verification tables',
    mirrors: 'Verify every requirement names a real test',
    commands: ['python3 .specify/scripts/check_verification.py'],
  ),
  PreflightStep(
    name: 'Analyze',
    mirrors: 'Analyze',
    commands: ['flutter analyze --fatal-infos --fatal-warnings'],
  ),
  PreflightStep(
    name: 'Test',
    mirrors: 'Test',
    commands: ['flutter test --coverage --exclude-tags golden'],
  ),
  PreflightStep(
    name: 'Coverage',
    mirrors: 'Enforce coverage threshold',
    commands: ['dart run tool/check_coverage.dart --min $coverageMinimum'],
  ),
];

/// Steps of the CI `verify` job that preflight deliberately does not run, each
/// with the reason. An entry here is the only alternative to mirroring a step.
const ciOnlySteps = <String, String>{
  'Install sqlite3':
      'Runner setup. A machine that can run the suite already has it.',
  'Install dependencies':
      'Runner setup. A working checkout has already run `flutter pub get`.',
  'Verify pubspec.lock is reproducible':
      'Only meaningful on the Flutter version CI pins. On any other toolchain '
      'it reports a difference that is the machine, not the change.',
  'Upload coverage report':
      'Publishes an artefact from the runner. Nothing to check locally.',
};

/// The paths a stale-codegen report is scoped to. Same two CI diffs.
const generatedPaths = ['*.g.dart', 'lib/src/l10n/generated'];

/// Where `flutter gen-l10n` writes the keys missing from a locale.
const untranslatedReport = 'lib/src/l10n/untranslated.json';

final _nativeOnlyImport = RegExp(
  r"^import 'dart:(ffi|mirrors)'|^import 'package:drift/native\.dart'",
);

/// Whether [line] imports a library that cannot compile for web.
///
/// The same pattern CI greps for. `dart:io` is deliberately absent — it
/// compiles for web and throws at runtime; see the comment on the CI step.
bool isNativeOnlyImport(String line) => _nativeOnlyImport.hasMatch(line);

/// Whether the contents of [untranslatedReport] list any missing message.
bool hasUntranslatedMessages(String contents) {
  final squeezed = contents.replaceAll(RegExp(r'\s'), '');
  return squeezed.isNotEmpty && squeezed != '{}';
}

/// Whether a change to [paths] has to run the emulator suite: the security
/// rules, and the Cloud Functions that run beside them.
bool touchesRules(Iterable<String> paths) => paths.any(
  (path) =>
      path.endsWith('.rules') ||
      path.startsWith('test_rules/') ||
      path.startsWith('functions/') ||
      path == 'firebase.json',
);

/// The `name:` of every named step in [job], in order.
///
/// A line scan rather than a YAML parser, so the tool keeps needing nothing
/// beyond the Dart SDK (0007-R7). It relies on the workflow's own layout: jobs
/// at two spaces, steps at six.
List<String> namedSteps(List<String> workflow, {required String job}) {
  final jobHeader = RegExp(r'^  ([A-Za-z0-9_-]+):\s*$');
  final stepName = RegExp(r'^      - name:\s*(.+?)\s*$');
  final names = <String>[];
  var inside = false;

  for (final line in workflow) {
    final header = jobHeader.firstMatch(line);
    if (header != null) {
      inside = header.group(1) == job;
      continue;
    }
    if (!inside) continue;
    final match = stepName.firstMatch(line);
    if (match != null) names.add(match.group(1)!);
  }
  return names;
}

/// The value of a workflow-level `env:` entry, unquoted, or null if absent.
String? workflowEnv(List<String> workflow, String name) {
  final entry = RegExp('^  $name:\\s*"?([^"\\s]+)"?\\s*\$');
  for (final line in workflow) {
    final match = entry.firstMatch(line);
    if (match != null) return match.group(1);
  }
  return null;
}
