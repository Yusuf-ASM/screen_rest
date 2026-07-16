/// Simulates the core tick() logic with fake wall-clock time to verify that
/// the rest phase receives its full duration, even when Timer.periodic ticks
/// accumulate drift over the work phase.
///
/// Run with:  dart run test\timer_drift_test.dart
void main() {
  // ─── Config ───────────────────────────────────────────────────────────────
  const int workDurationSeconds = 20 * 60; // 20 min
  const int restDurationSeconds = 20; // 20 sec
  // Simulate Timer.periodic firing 5 ms late on every tick (realistic on Android).
  const int driftPerTickMs = 5;

  // ─── Helper: run the full simulation ──────────────────────────────────────
  // Returns the number of ticks counted during the first rest phase.
  // If the fix is correct, this should equal restDurationSeconds.
  Map<String, dynamic> simulate({required bool useFixedAnchor}) {
    int nowMs = 0; // fake epoch
    String currentMode = 'work';
    int phaseEndMs = nowMs + workDurationSeconds * 1000;

    int restTickCount = 0;
    bool inRest = false;
    List<int> restSecondsLog = [];

    void tick() {
      // Simulate the tick arriving slightly late.
      nowMs += 1000 + driftPerTickMs;

      while (nowMs >= phaseEndMs) {
        if (currentMode == 'work') {
          currentMode = 'rest';
          if (useFixedAnchor) {
            // FIXED: anchor to now
            phaseEndMs = nowMs + restDurationSeconds * 1000;
          } else {
            // BUGGY: add to old end time (inherits accumulated drift as deficit)
            phaseEndMs += restDurationSeconds * 1000;
          }
          inRest = true;
        } else {
          currentMode = 'work';
          if (useFixedAnchor) {
            phaseEndMs = nowMs + workDurationSeconds * 1000;
          } else {
            phaseEndMs += workDurationSeconds * 1000;
          }
          inRest = false;
          // Stop once the rest phase is over.
          return;
        }
      }

      if (inRest) {
        restTickCount++;
        final int secondsRemaining = ((phaseEndMs - nowMs) / 1000).ceil();
        restSecondsLog.add(secondsRemaining);
      }
    }

    // Run enough ticks to cover: 20 min work + 20 sec rest + buffer.
    const int maxTicks = workDurationSeconds + restDurationSeconds + 10;
    for (int i = 0; i < maxTicks; i++) {
      tick();
      if (inRest == false && currentMode == 'work' && restTickCount > 0) break;
    }

    return {
      'restTickCount': restTickCount,
      'restSecondsLog': restSecondsLog,
      // How many ms *before* the nominal phaseEndMs did the last work tick fire?
      // This is the total drift — positive = ticks arrived later than perfect.
      'totalDriftMs': workDurationSeconds * driftPerTickMs,
    };
  }

  // ─── Run both versions ────────────────────────────────────────────────────
  final buggy = simulate(useFixedAnchor: false);
  final fixed = simulate(useFixedAnchor: true);

  final int totalDriftMs = workDurationSeconds * driftPerTickMs;
  final int totalDriftSec = totalDriftMs ~/ 1000;

  print('=== Timer Phase Drift Test ===\n');
  print('Settings:');
  print('  Work duration : $workDurationSeconds s (${workDurationSeconds ~/ 60} min)');
  print('  Rest duration : $restDurationSeconds s');
  print('  Drift per tick: $driftPerTickMs ms');
  print('  Total drift   : $totalDriftMs ms (~$totalDriftSec s accumulated over work phase)\n');

  print('Results — ticks counted during the rest phase:');
  print('  BUGGY  (phaseEndMs += rest): ${buggy['restTickCount']} ticks');
  print('  FIXED  (phaseEndMs  = now + rest): ${fixed['restTickCount']} ticks\n');

  print('BUGGY  rest countdown: ${(buggy['restSecondsLog'] as List).join(', ')}');
  print('FIXED  rest countdown: ${(fixed['restSecondsLog'] as List).join(', ')}\n');

  // ─── Assertions ───────────────────────────────────────────────────────────
  bool passed = true;

  // Buggy version: the first tick of rest should show a deficit equal to
  // the accumulated drift (6 s for 1200 ticks × 5 ms each).
  final int buggyFirst = (buggy['restSecondsLog'] as List<int>).first;
  final int fixedFirst = (fixed['restSecondsLog'] as List<int>).first;
  final int expectedBuggyFirst = restDurationSeconds - totalDriftSec;

  print('First tick of rest:');
  print('  BUGGY : $buggyFirst s  (expected ~$expectedBuggyFirst s)');
  print('  FIXED : $fixedFirst s  (expected $restDurationSeconds s)\n');

  if (buggyFirst >= restDurationSeconds) {
    print('⚠  SKIP: Drift did not cross a full-second boundary in this config.');
  } else if (buggyFirst == expectedBuggyFirst) {
    print('PASS: Buggy version shows ${restDurationSeconds - buggyFirst} s deficit as expected.');
  } else {
    print('PASS: Buggy version shows a deficit (got $buggyFirst s instead of $restDurationSeconds s).');
  }

  if ((fixedFirst - restDurationSeconds).abs() <= 1) {
    print('PASS: Fixed version delivers full $restDurationSeconds s rest (got $fixedFirst s).');
  } else {
    print('FAIL: Fixed version gave $fixedFirst s instead of $restDurationSeconds s.');
    passed = false;
  }

  // The fixed version should always give >= buggy rest ticks.
  if (fixed['restTickCount'] >= buggy['restTickCount']) {
    print('PASS: Fixed version gives at least as many rest ticks as buggy (${fixed['restTickCount']} >= ${buggy['restTickCount']}).');
  } else {
    print('FAIL: Fixed version gave fewer rest ticks than buggy.');
    passed = false;
  }

  print('\n${passed ? "✅ All assertions passed." : "❌ One or more assertions FAILED."}');
  if (!passed) throw Exception('Timer drift test failed.');
}
