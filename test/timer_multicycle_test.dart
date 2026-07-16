/// Multi-cycle timer test: runs 5 full work+rest cycles and checks that
/// every rest phase gets its full duration.
///
/// This tests whether the leak persists across multiple cycles.
///
/// Run with:  dart run test\timer_multicycle_test.dart

void main() {
  const int workSec = 20 * 60;
  const int restSec = 20;
  const int cycles = 5;
  // 5ms per tick drift — realistic for Android foreground service
  const int tickMs = 1005;

  print('=== Multi-Cycle Timer Test ===\n');
  print('$cycles cycles of: work=${workSec ~/ 60}min + rest=${restSec}s  |  tick=$tickMs ms\n');

  for (final useFixed in [false, true]) {
    final label = useFixed ? 'FIXED ' : 'BUGGY ';
    print('$label version:');

    int nowMs = 0;
    String mode = 'work';
    int phaseEndMs = workSec * 1000;
    bool allPassed = true;

    for (int cycle = 1; cycle <= cycles; cycle++) {
      // Run ticks until we enter rest
      int restStartMs = 0;
      int restEndMs = 0;

      // Phase 1: Work until transition
      while (true) {
        nowMs += tickMs;
        if (nowMs >= phaseEndMs) {
          // Transition to rest
          if (useFixed) {
            phaseEndMs = nowMs + restSec * 1000;
          } else {
            phaseEndMs += restSec * 1000;
          }
          mode = 'rest';
          restStartMs = nowMs;
          break;
        }
      }

      // Phase 2: Rest until transition back to work
      while (true) {
        nowMs += tickMs;
        if (nowMs >= phaseEndMs) {
          // Transition to work
          if (useFixed) {
            phaseEndMs = nowMs + workSec * 1000;
          } else {
            phaseEndMs += workSec * 1000;
          }
          mode = 'work';
          restEndMs = nowMs;
          break;
        }
      }

      final restMs = restEndMs - restStartMs;
      final restTicks = (restMs / tickMs).floor();
      final ok = restMs >= restSec * 1000;
      if (!ok) allPassed = false;

      print('  Cycle $cycle: rest duration = ${restMs}ms (~$restTicks ticks)  ${ok ? "✅" : "❌ LEAK (expected ${restSec * 1000}ms)"}');
    }

    print('  ${allPassed ? "✅ All cycles passed" : "❌ Leak detected"}\n');
  }
}
