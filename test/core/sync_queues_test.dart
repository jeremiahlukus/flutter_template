import 'dart:async';

import 'package:flutter_template/src/core/sync/sync_queues.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SyncQueues', () {
    test('runs every registered flusher', () async {
      final queues = SyncQueues();
      final ran = <String>[];
      queues
        ..register(() async => ran.add('a'))
        ..register(() async => ran.add('b'));

      await queues.flushAll();

      expect(ran, ['a', 'b']);
    });

    test('a flusher that throws does not stop the others', () async {
      final queues = SyncQueues();
      var ran = false;
      queues
        ..register(() async => throw StateError('offline'))
        ..register(() async => ran = true);

      await expectLater(queues.flushAll(), completes);
      expect(ran, isTrue);
    });

    test('a flusher that never finishes is abandoned at the timeout', () async {
      final queues = SyncQueues()..register(() => Completer<void>().future);

      await expectLater(
        queues.flushAll(timeout: const Duration(milliseconds: 10)),
        completes,
      );
    });

    test('an unregistered flusher is not run again', () async {
      final queues = SyncQueues();
      var runs = 0;
      final unregister = queues.register(() async => runs++);

      await queues.flushAll();
      unregister();
      await queues.flushAll();

      expect(runs, 1);
    });
  });
}
