// Offline projection of R5828 / R6301 -> R5829 and R8982.
// The observer models the R588 boundary, not an Android scheduling service.
import 'runner_start.dart';
import 'fixture_clock.dart';

class RunnerHandoff {
  RunnerHandoff(this.start);
  final RunnerStart start;

  void notify({
    required int previous,
    required void Function(int) publish,
    bool from6301 = false,
  }) {
    start.savedFlag = from6301;
    publish(previous + 1);
  }

  Future<void> receive({
    required bool Function() issue,
    required Future<Object?> Function() confirm,
    required StartPlan Function() plan,
    required int Function() now,
    required bool manual,
  }) => start.enter(
    from8982: true,
    issue: issue,
    confirm: confirm,
    plan: plan,
    manual: manual,
    now: now,
  );
}

// Lab policy only. The host explicitly provides the wake-up delay.
// This models replacement and teardown without a real wall clock.
class FixtureWake {
  FixtureWake(this.time, this.handoff);
  final FixtureClock time;
  final RunnerHandoff handoff;
  void Function()? _cancel;
  int _ticket = 0;
  void cancel() {
    _ticket++;
    _cancel?.call();
    _cancel = null;
  }

  void arm(Duration delay, Future<void> Function() deliver) {
    if (delay.inMilliseconds <= 0 || delay.inMicroseconds % 1000 != 0)
      throw ArgumentError.value(delay);
    cancel();
    final ticket = _ticket;
    final state = handoff.start.clock.results.runner;
    final epoch = state.generation;
    _cancel = time.add(delay, false, () async {
      if (ticket != _ticket) return;
      _cancel = null;
      if (!state.attached || state.active || state.generation != epoch) return;
      await deliver();
    });
  }
}
