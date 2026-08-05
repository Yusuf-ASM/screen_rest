/// Pure phase-advance math for the countdown, kept free of any Flutter or
/// platform dependency so it can be exercised directly by tests.
library;

const String workMode = 'work';
const String restMode = 'rest';

/// Durations below this are rejected. A zero duration would make a phase end
/// the instant it starts, which previously allowed the advance loop to spin
/// forever inside the service isolate.
const int minimumPhaseSeconds = 1;

int clampPhaseSeconds(int seconds) =>
    seconds < minimumPhaseSeconds ? minimumPhaseSeconds : seconds;

class PhaseState {
  final String mode;
  final int phaseEndMs;
  final int secondsRemaining;

  /// True when this advance crossed a phase boundary, meaning the caller should
  /// fire the alert notification for [mode].
  final bool transitioned;

  const PhaseState({
    required this.mode,
    required this.phaseEndMs,
    required this.secondsRemaining,
    required this.transitioned,
  });
}

/// Recomputes the countdown from the wall clock.
///
/// [phaseEndMs] is the absolute epoch-ms at which the current phase ends, and is
/// the source of truth while running — deriving [PhaseState.secondsRemaining]
/// from it keeps the countdown accurate even when `Timer.periodic` ticks are
/// dropped by doze or isolate throttling.
///
/// When the deadline has passed the next phase is anchored to [nowMs] rather
/// than added to the old [phaseEndMs]. Adding would carry accumulated tick drift
/// forward as a deficit: at ~5ms of lateness per tick, a 20-minute work phase
/// would steal ~6 seconds from the 20-second rest break that follows. Anchoring
/// also gives the better result after a long doze — the user gets one whole rest
/// break starting now instead of being fast-forwarded past several of them.
///
/// Because each phase is anchored to [nowMs], at most one boundary is ever
/// crossed per call.
PhaseState advancePhase({
  required int nowMs,
  required int phaseEndMs,
  required String mode,
  required int workSeconds,
  required int restSeconds,
}) {
  final int safeWorkSeconds = clampPhaseSeconds(workSeconds);
  final int safeRestSeconds = clampPhaseSeconds(restSeconds);

  String currentMode = mode;
  int currentPhaseEndMs = phaseEndMs;
  bool transitioned = false;

  if (nowMs >= currentPhaseEndMs) {
    if (currentMode == workMode) {
      currentMode = restMode;
      currentPhaseEndMs = nowMs + safeRestSeconds * 1000;
    } else {
      currentMode = workMode;
      currentPhaseEndMs = nowMs + safeWorkSeconds * 1000;
    }
    transitioned = true;
  }

  int secondsRemaining = ((currentPhaseEndMs - nowMs) / 1000).ceil();
  if (secondsRemaining < 0) secondsRemaining = 0;

  return PhaseState(
    mode: currentMode,
    phaseEndMs: currentPhaseEndMs,
    secondsRemaining: secondsRemaining,
    transitioned: transitioned,
  );
}

/// Remaining whole seconds until [phaseEndMs], never negative.
int secondsUntil(int phaseEndMs, int nowMs) {
  final int remaining = ((phaseEndMs - nowMs) / 1000).ceil();
  return remaining < 0 ? 0 : remaining;
}
