import 'package:flutter_test/flutter_test.dart';
import 'package:screen_rest/services/timer_phase.dart';

/// Drives [advancePhase] the way the service isolate does — one call per tick —
/// and reports the wall-clock milliseconds the rest phase actually lasted.
///
/// [tickMs] is how far the clock moves per tick. `Timer.periodic` does not
/// guarantee exact intervals: it drifts a few ms under normal load and can be
/// throttled to several seconds in doze, so the countdown has to stay correct
/// for any value here.
int measureRestDurationMs({
  required int workSeconds,
  required int restSeconds,
  required int tickMs,
  int dozeGapMsAtEndOfWork = 0,
}) {
  int nowMs = 0;
  String mode = workMode;
  int phaseEndMs = workSeconds * 1000;

  int restStartMs = 0;
  int tickCount = 0;
  // Ticks needed to cover one whole work+rest interval at this tick rate, with
  // headroom. Bounded so a regression fails rather than looping forever.
  final int maxTicks = ((workSeconds + restSeconds) * 1000 ~/ tickMs) * 3;

  while (tickCount < maxTicks) {
    final bool atEndOfWork =
        dozeGapMsAtEndOfWork > 0 && mode == workMode && tickCount == workSeconds - 1;
    nowMs += atEndOfWork ? dozeGapMsAtEndOfWork : tickMs;
    tickCount++;

    final PhaseState phase = advancePhase(
      nowMs: nowMs,
      phaseEndMs: phaseEndMs,
      mode: mode,
      workSeconds: workSeconds,
      restSeconds: restSeconds,
    );
    phaseEndMs = phase.phaseEndMs;

    if (phase.transitioned) {
      if (phase.mode == restMode) {
        restStartMs = nowMs;
      } else {
        return nowMs - restStartMs;
      }
    }
    mode = phase.mode;
  }

  fail('Rest phase never completed within $maxTicks ticks');
}

void main() {
  const int workSeconds = 20 * 60;
  const int restSeconds = 20;
  const int restMs = restSeconds * 1000;

  group('advancePhase keeps the rest break at full length', () {
    // Each of these previously lost time: anchoring the next deadline to the
    // old one carried accumulated tick lateness forward as a deficit, so a
    // 20-minute work phase at 5ms/tick drift stole ~6s from the rest break.
    final Map<String, int> tickScenarios = {
      'normal drift (1005ms/tick)': 1005,
      'mild throttle (1100ms/tick)': 1100,
      '2x throttle (2000ms/tick)': 2000,
      '5x throttle (5000ms/tick)': 5000,
    };

    tickScenarios.forEach((name, tickMs) {
      test(name, () {
        final int measured = measureRestDurationMs(
          workSeconds: workSeconds,
          restSeconds: restSeconds,
          tickMs: tickMs,
        );
        expect(measured, greaterThanOrEqualTo(restMs));
        // One tick of overshoot is inherent: the boundary is only observed when
        // a tick lands past it.
        expect(measured, lessThan(restMs + tickMs));
      });
    });

    test('a single 30s doze gap at the end of the work phase', () {
      final int measured = measureRestDurationMs(
        workSeconds: workSeconds,
        restSeconds: restSeconds,
        tickMs: 1000,
        dozeGapMsAtEndOfWork: 30000,
      );
      expect(measured, greaterThanOrEqualTo(restMs));
    });

    test('five consecutive cycles do not accumulate a deficit', () {
      int nowMs = 0;
      String mode = workMode;
      int phaseEndMs = workSeconds * 1000;
      const int tickMs = 1005;

      // Enough ticks to cover one work+rest cycle several times over. Bounded so
      // a regression fails the test instead of hanging it.
      final int maxTicksPerCycle =
          ((workSeconds + restSeconds) * 1000 ~/ tickMs) * 3;

      for (int cycle = 1; cycle <= 5; cycle++) {
        int restStartMs = 0;
        bool cycleDone = false;
        int ticks = 0;

        while (!cycleDone) {
          ticks++;
          if (ticks > maxTicksPerCycle) {
            fail('Cycle $cycle did not complete within $maxTicksPerCycle ticks');
          }
          nowMs += tickMs;
          final PhaseState phase = advancePhase(
            nowMs: nowMs,
            phaseEndMs: phaseEndMs,
            mode: mode,
            workSeconds: workSeconds,
            restSeconds: restSeconds,
          );
          phaseEndMs = phase.phaseEndMs;

          if (phase.transitioned) {
            if (phase.mode == restMode) {
              restStartMs = nowMs;
            } else {
              expect(
                nowMs - restStartMs,
                greaterThanOrEqualTo(restMs),
                reason: 'cycle $cycle lost rest time',
              );
              cycleDone = true;
            }
          }
          mode = phase.mode;
        }
      }
    });
  });

  group('advancePhase transitions', () {
    test('work rolls into rest exactly once when the deadline passes', () {
      final PhaseState phase = advancePhase(
        nowMs: 1000,
        phaseEndMs: 1000,
        mode: workMode,
        workSeconds: workSeconds,
        restSeconds: restSeconds,
      );

      expect(phase.transitioned, isTrue);
      expect(phase.mode, restMode);
      expect(phase.phaseEndMs, 1000 + restMs);
      expect(phase.secondsRemaining, restSeconds);
    });

    test('rest rolls back into work', () {
      final PhaseState phase = advancePhase(
        nowMs: 5000,
        phaseEndMs: 4000,
        mode: restMode,
        workSeconds: workSeconds,
        restSeconds: restSeconds,
      );

      expect(phase.transitioned, isTrue);
      expect(phase.mode, workMode);
      expect(phase.phaseEndMs, 5000 + workSeconds * 1000);
    });

    test('a long gap still yields one whole rest break, not several skipped', () {
      // Two hours asleep mid-work. Fast-forwarding through every elapsed
      // boundary would land the user back in a work phase having had no break
      // at all; they should get one full break starting now instead.
      const int twoHoursMs = 2 * 60 * 60 * 1000;
      final PhaseState phase = advancePhase(
        nowMs: twoHoursMs,
        phaseEndMs: 1000,
        mode: workMode,
        workSeconds: workSeconds,
        restSeconds: restSeconds,
      );

      expect(phase.transitioned, isTrue);
      expect(phase.mode, restMode);
      expect(phase.secondsRemaining, restSeconds);
    });

    test('no transition before the deadline', () {
      final PhaseState phase = advancePhase(
        nowMs: 1000,
        phaseEndMs: 6000,
        mode: workMode,
        workSeconds: workSeconds,
        restSeconds: restSeconds,
      );

      expect(phase.transitioned, isFalse);
      expect(phase.mode, workMode);
      expect(phase.phaseEndMs, 6000);
      expect(phase.secondsRemaining, 5);
    });

    test('secondsRemaining rounds up and never goes negative', () {
      expect(secondsUntil(1500, 1000), 1);
      expect(secondsUntil(1001, 1000), 1);
      expect(secondsUntil(1000, 1000), 0);
      expect(secondsUntil(500, 1000), 0);
    });
  });

  group('degenerate durations cannot hang the service', () {
    test('zero durations are clamped instead of ending the phase instantly', () {
      expect(clampPhaseSeconds(0), minimumPhaseSeconds);
      expect(clampPhaseSeconds(-5), minimumPhaseSeconds);
      expect(clampPhaseSeconds(20), 20);
    });

    test('a zero duration still advances the deadline past now', () {
      final PhaseState phase = advancePhase(
        nowMs: 1000,
        phaseEndMs: 1000,
        mode: workMode,
        workSeconds: 0,
        restSeconds: 0,
      );

      expect(phase.phaseEndMs, greaterThan(1000));
    });
  });
}
