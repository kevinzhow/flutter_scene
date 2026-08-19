import 'package:flutter_scene/src/fscene/realize/load_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('checkpoint yields once its frame budget is exhausted', () async {
    var yields = 0;
    final scheduler = FsceneLoadScheduler(
      frameBudget: Duration.zero,
      onYield: () async {
        yields += 1;
      },
    );

    await scheduler.checkpoint();
    await scheduler.checkpoint();

    expect(yields, 2);
  });

  test('checkpoint stays on the current frame while under budget', () async {
    var yields = 0;
    final scheduler = FsceneLoadScheduler(
      frameBudget: const Duration(days: 1),
      onYield: () async {
        yields += 1;
      },
    );

    await scheduler.checkpoint();

    expect(yields, 0);
  });

  test('forced checkpoint aligns work to a new frame', () async {
    var yields = 0;
    final scheduler = FsceneLoadScheduler(
      frameBudget: const Duration(days: 1),
      onYield: () async {
        yields += 1;
      },
    );

    await scheduler.checkpoint(force: true);

    expect(yields, 1);
  });
}
