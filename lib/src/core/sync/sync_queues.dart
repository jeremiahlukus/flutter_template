import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_template/src/core/logging/app_logger.dart';

/// Uploads whatever one feature has queued locally.
typedef QueueFlusher = Future<void> Function();

/// Every feature's "push what is queued", in one place.
///
/// Exists so code that must not know which features there are — the sign-out
/// flow — can still say "upload everything you can first". A feature with an
/// offline queue registers its flusher here; nothing imports the feature.
class SyncQueues {
  final _flushers = <QueueFlusher>[];

  /// Adds [flusher]; call the returned function to remove it again.
  void Function() register(QueueFlusher flusher) {
    _flushers.add(flusher);
    return () => _flushers.remove(flusher);
  }

  /// Runs every flusher, and never throws.
  ///
  /// Bounded by [timeout] because a Firestore write made offline does not fail
  /// — it waits for the network, and a sign-out must not wait with it. Whatever
  /// did not finish is simply still queued; the caller counts what is left.
  Future<void> flushAll({Duration timeout = const Duration(seconds: 5)}) async {
    for (final flusher in List.of(_flushers)) {
      try {
        await flusher().timeout(timeout);
      } on Object catch (error) {
        AppLogger.instance.w('A sync queue could not be flushed: $error');
      }
    }
  }
}

final syncQueuesProvider = Provider<SyncQueues>((ref) => SyncQueues());
