import 'package:flutter/foundation.dart';

/// Lets a cooperative scene load return control until the UI has rendered
/// another frame.
typedef FsceneYieldCallback = Future<void> Function();

/// Tracks main-isolate work and yields whenever it consumes its frame budget.
@internal
final class FsceneLoadScheduler {
  FsceneLoadScheduler({
    required this.frameBudget,
    required this.onYield,
    this.uploadChunkBytes = 256 * 1024,
  }) : assert(!frameBudget.isNegative),
       assert(uploadChunkBytes > 0),
       _stopwatch = Stopwatch()..start();

  final Duration frameBudget;
  final FsceneYieldCallback onYield;

  /// Upper bound for a single synchronous host-to-GPU buffer copy.
  final int uploadChunkBytes;

  final Stopwatch _stopwatch;

  Future<void> checkpoint({bool force = false}) async {
    if (!force && _stopwatch.elapsed < frameBudget) {
      return;
    }
    _stopwatch.stop();
    await onYield();
    _stopwatch
      ..reset()
      ..start();
  }
}
