// A CLI tool's whole job is writing to stdout.
// ignore_for_file: avoid_print
import 'dart:io';

import 'preflight_plan.dart';

/// Runs every check CI's `verify` job runs, in CI's order, with one command.
///
/// The gates used to exist as a list retyped into six documents, and the copy
/// people actually ran was the one in their head — which had fallen behind CI by
/// three checks. The list now lives in `preflight_plan.dart`, and
/// `test/tool/preflight_test.dart` fails when it and the workflow disagree.
///
/// It fixes what it can rather than reporting it: formatting is applied and
/// generated code is rebuilt, and anything that changed as a result is listed at
/// the end so it gets committed.
///
/// Usage:
///   dart run tool/preflight.dart              every gate; the rules suite too
///                                             if a rules file changed
///   dart run tool/preflight.dart --rules      force the rules suite
///   dart run tool/preflight.dart --goldens    also compare goldens (macOS)
Future<void> main(List<String> args) async {
  if (args.contains('--help') || args.contains('-h')) {
    print(_usage);
    return;
  }
  final unknown = args.where((a) => !_flags.contains(a)).toList();
  if (unknown.isNotEmpty) {
    stderr.writeln('Unknown argument: ${unknown.join(' ')}\n\n$_usage');
    exit(64);
  }
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Run this from the repository root.');
    exit(64);
  }

  final notes = <String>[];
  final timings = <String, Duration>{};
  final generatedBefore = await _generatedState();

  for (final step in preflightSteps) {
    final watch = Stopwatch()..start();
    final ok = await _run(step);
    timings[step.name] = watch.elapsed;
    if (!ok) _fail(step.name, 'CI step: ${step.mirrors}', timings);

    if (step.mirrors == 'Verify generated code is up to date' &&
        await _generatedState() != generatedBefore) {
      notes.add(
        'Generated code was stale and has been rebuilt. Commit it, or CI '
        'fails at "${step.mirrors}".',
      );
    }
  }

  final rules = args.contains('--rules') || touchesRules(await _changedPaths());
  if (rules) {
    final watch = Stopwatch()..start();
    final ok = await _rulesSuite();
    timings['Security rules'] = watch.elapsed;
    if (!ok) _fail('Security rules', 'CI job: rules', timings);
  } else {
    notes.add('Rules suite skipped — no rules file changed. Force: --rules');
  }

  if (args.contains('--goldens')) {
    final watch = Stopwatch()..start();
    final ok = await _shell('flutter test --tags golden');
    timings['Goldens'] = watch.elapsed;
    if (!ok) _fail('Goldens', 'CI job: goldens', timings);
  }

  _summary(timings);
  for (final note in notes) {
    print('  note: $note');
  }
  print('\n✅ Preflight passed.');
}

const _flags = {'--rules', '--goldens'};

const _usage = '''
Runs every check the CI verify job runs, in the same order.

  dart run tool/preflight.dart [--rules] [--goldens]

  --rules     run the security-rules suite even if no rules file changed
  --goldens   also compare golden files (they are pinned to macOS)''';

Future<bool> _run(PreflightStep step) async {
  print('\n── ${step.name} ${'─' * (60 - step.name.length)}');
  switch (step.builtin) {
    case 'translations':
      return _translations();
    case 'web':
      return _webCompatible();
  }
  for (final command in step.commands) {
    if (!await _shell(command)) return false;
  }
  return true;
}

/// Runs [command] with this process's stdio, so its output is what CI's is.
Future<bool> _shell(String command, {String? workingDirectory}) async {
  print('\$ $command');
  final parts = command.split(' ');
  try {
    final process = await Process.start(
      parts.first,
      parts.sublist(1),
      mode: ProcessStartMode.inheritStdio,
      workingDirectory: workingDirectory,
      // `flutter` and `npm` are batch files on Windows.
      runInShell: Platform.isWindows,
    );
    return await process.exitCode == 0;
  } on ProcessException catch (error) {
    stderr.writeln('Could not start `${parts.first}`: ${error.message}');
    return false;
  }
}

bool _translations() {
  final report = File(untranslatedReport);
  if (!report.existsSync()) {
    print('No $untranslatedReport — nothing reported missing.');
    return true;
  }
  final contents = report.readAsStringSync();
  if (!hasUntranslatedMessages(contents)) {
    print('Every message is translated.');
    return true;
  }
  stderr.writeln('Untranslated messages found:\n$contents');
  return false;
}

bool _webCompatible() {
  final offenders = <String>[];
  final sources = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'));

  for (final file in sources) {
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      if (isNativeOnlyImport(lines[i])) {
        offenders.add('${file.path}:${i + 1}: ${lines[i]}');
      }
    }
  }
  if (offenders.isEmpty) {
    print('lib/ is web-compatible.');
    return true;
  }
  stderr.writeln(
    'lib/ imports a library that cannot compile for web:\n'
    '${offenders.join('\n')}\n'
    'Move it to test/, or split the native path behind a conditional import '
    'so no lib/ file imports it directly.',
  );
  return false;
}

Future<bool> _rulesSuite() async {
  print('\n── Security rules ${'─' * 46}');
  // The Functions emulator loads functions/index.js for real, so it needs its
  // dependencies as much as the suite needs its own.
  for (final dir in ['test_rules', 'functions']) {
    if (!Directory('$dir/node_modules').existsSync() &&
        !await _shell('npm ci', workingDirectory: dir)) {
      return false;
    }
  }
  return await _shell('npm test', workingDirectory: 'test_rules');
}

/// A fingerprint of the generated files, to tell whether rebuilding moved them.
Future<String> _generatedState() async {
  final diff = await _git(['diff', '--', ...generatedPaths]);
  final untracked = await _git([
    'status',
    '--porcelain',
    '--',
    ...generatedPaths,
  ]);
  return '$diff\n$untracked';
}

/// Everything this branch has changed: uncommitted, untracked, and committed
/// since it left the default branch. Empty if git cannot say.
Future<List<String>> _changedPaths() async {
  final paths = <String>{
    ...(await _git(['diff', '--name-only', 'HEAD'])).split('\n'),
    ...(await _git(['ls-files', '--others', '--exclude-standard'])).split('\n'),
  };
  for (final base in const ['origin/master', 'origin/main']) {
    final committed = await _git(['diff', '--name-only', '$base...HEAD']);
    paths.addAll(committed.split('\n'));
  }
  return paths.where((path) => path.isNotEmpty).toList();
}

Future<String> _git(List<String> args) async {
  try {
    final result = await Process.run('git', args);
    return result.exitCode == 0 ? (result.stdout as String).trim() : '';
  } on ProcessException {
    return '';
  }
}

void _summary(Map<String, Duration> timings) {
  print('\n── Summary ${'─' * 53}');
  for (final entry in timings.entries) {
    final seconds = (entry.value.inMilliseconds / 1000).toStringAsFixed(1);
    print('  ${entry.key.padRight(22)} ${seconds.padLeft(6)}s');
  }
}

Never _fail(String step, String ciEquivalent, Map<String, Duration> timings) {
  _summary(timings);
  stderr.writeln('\n❌ Preflight failed at "$step" ($ciEquivalent).');
  exit(1);
}
