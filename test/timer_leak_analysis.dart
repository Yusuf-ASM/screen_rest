/// Deep timer leak analysis.
///
/// The real issue: Timer.periodic does NOT guarantee 1-second intervals.
/// On Android, background isolates can get ticks throttled to 2s, 5s, or
/// longer in Doze mode. We need to test what actually happens when ticks
/// arrive later than 1 second.
///
/// Three scenarios are tested:
///   A) 1 tick every 1005ms (small drift, normal foreground)
///   B) 1 tick every 2000ms (2x throttled — common in partial Doze)
///   C) 1 tick every 5000ms (5x throttled — common in full Doze)
///
/// For each scenario we measure the actual wall-clock rest duration (ms)
/// that the user experiences, for both buggy and fixed code.
///
/// Run with:  dart run test\timer_leak_analysis.dart

void main() {
  const int workSec = 20 * 60;
  const int restSec = 20;

  print('=== Timer Leak Analysis ===\n');
  print('Work: ${workSec ~/ 60} min  |  Rest: $restSec sec\n');
  print('${'Scenario'.padRight(35)} ${'BUGGY restMs'.padLeft(14)} ${'FIXED restMs'.padLeft(14)} ${'Expected'.padLeft(14)}');
  print('─' * 80);

  final scenarios = [
    ('Normal (1005ms/tick)',    1005),
    ('Mild throttle (1100ms/tick)', 1100),
    ('2× throttle (2000ms/tick)', 2000),
    ('5× throttle (5000ms/tick)', 5000),
    ('30s Doze gap (single 30s gap at end of work)', -30000),
  ];

  for (final s in scenarios) {
    final name = s.$1;
    final intervalMs = s.$2;

    final buggy = _simulate(workSec, restSec, intervalMs, useFixedAnchor: false);
    final fixed = _simulate(workSec, restSec, intervalMs, useFixedAnchor: true);

    final bStr = '${buggy}ms'.padLeft(14);
    final fStr = '${fixed}ms'.padLeft(14);
    final eStr = '${restSec * 1000}ms'.padLeft(14);

    final bBad = buggy < restSec * 1000 ? ' ❌' : '';
    final fBad = fixed < restSec * 1000 ? ' ❌' : '';

    print('${name.padRight(35)} $bStr$bBad $fStr$fBad $eStr');
  }

  print('\n');
  print('Explanation of leak:');
  print('  The "rest wall-clock ms" is how many ms elapse from the first rest tick');
  print('  to when work resumes. If it is less than ${restSec * 1000}ms, the user gets');
  print('  a shortened rest break — the "leak" they reported.\n');
}

/// Returns the actual wall-clock milliseconds of the rest phase.
/// [intervalMs] is ms per tick. If negative, it is a special "doze gap" at
/// end of work (single large gap, rest of ticks normal 1000ms).
int _simulate(int workSec, int restSec, int intervalMs, {required bool useFixedAnchor}) {
  int nowMs = 0;
  String mode = 'work';
  int phaseEndMs = workSec * 1000;

  bool inRest = false;
  int restStartMs = 0;
  int restEndMs = 0;

  bool specialDoze = intervalMs < 0;
  int dozeGapMs = -intervalMs;

  int tickCount = 0;

  while (true) {
    // Advance time
    if (specialDoze && mode == 'work' && tickCount == workSec - 1) {
      // Simulate a single Doze gap right at the end of work
      nowMs += dozeGapMs;
    } else {
      nowMs += specialDoze ? 1000 : intervalMs;
    }
    tickCount++;

    // tick() logic
    while (nowMs >= phaseEndMs) {
      if (mode == 'work') {
        mode = 'rest';
        if (useFixedAnchor) {
          phaseEndMs = nowMs + restSec * 1000;
        } else {
          phaseEndMs += restSec * 1000;
        }
        inRest = true;
        restStartMs = nowMs;
      } else {
        mode = 'work';
        if (useFixedAnchor) {
          phaseEndMs = nowMs + workSec * 1000;
        } else {
          phaseEndMs += workSec * 1000;
        }
        inRest = false;
        restEndMs = nowMs;
        return restEndMs - restStartMs;
      }
    }

    if (tickCount > (workSec + restSec) * 10) {
      // Safety exit
      return restEndMs - restStartMs;
    }
  }
}
