// R6760 prefix, R5841 / R8982, R16317 and R6263, offline evidence model.
// No input secrets. Confirmation and plan generation are explicit boundaries.
import 'runner_clock.dart';

typedef StartPlan = ({bool eligible, int? loginMicros, int? searchMicros});

int? firstMissing({
  required bool username,
  required bool password,
  required bool from,
  required bool to,
  required bool date,
  required bool train,
  required bool passenger,
}) {
  if (!username) return 11761;
  if (!password) return 11762;
  if (!from || !to) return 11763;
  if (!date) return 11764;
  if (!train) return 11765;
  if (!passenger) return 11634;
  return null; // Continue into payment validation. This is not approval.
}

int searchTimestamp(int now, int? target, bool use) {
  if (!use || target == null || target <= now) return 0;
  return (target - target % 1000) ~/ 1000;
}

class RunnerStart {
  RunnerStart(this.clock, {required this.savedFlag});
  final RunnerClock clock;
  bool savedFlag;
  int? targetMillis;
  final trace = <List<Object>>[];

  // R8982 consumes the cached argument before the activity guard.
  // R5841 uses the default false argument regardless of the cache.
  Future<void> enter({
    required bool from8982,
    required bool Function() issue,
    required Future<Object?> Function() confirm,
    required StartPlan Function() plan,
    required bool manual,
    required int Function() now,
  }) async {
    targetMillis = null;
    final runner = clock.results.runner;
    final flag = from8982 && savedFlag;
    if (from8982) {
      savedFlag = false;
      if (runner.active || !runner.attached) return;
    }
    if (!runner.attached) {
      trace.add(['guard', '0x61c5d8']);
      return;
    }
    trace.add(['validate']);
    if (issue()) {
      trace.add(['error']);
      return;
    }
    if (!flag) {
      trace.add(['confirm']);
      if (!identical(await confirm(), true) || !runner.attached) return;
    }
    trace.add(['plan']);
    final p = plan();
    var use = flag;
    if (!flag && !manual && p.eligible) {
      final login = p.loginMicros;
      if (login == null) {
        trace.add(['guard', '0x61c5e4']);
        return;
      }
      if (now() < login) {
        trace.add(['schedule']);
        return;
      }
      use = true;
    }
    trace.add(['target', use]);
    targetMillis = searchTimestamp(now(), p.searchMicros, use);
    trace.add(['start', targetMillis!]);
    // Join the separately probed R6867 and R6231 projections.
    clock.begin();
    clock.armPoll();
  }
}

// R6306 with the output of R6311 supplied as a synthetic opening instant.
// Inputs are already normalized as in the probe. No external time source.
({StartPlan plan, String label}) planAtOpening({
  required int openingMicros,
  required int nowMicros,
  required int delaySeconds,
  required String classCode,
  required bool tatkal,
}) {
  final search = openingMicros + delaySeconds.clamp(-60, 59).toInt() * 1000000;
  final label = tatkal
      ? (_ac.contains(classCode) ? 'Tatkal AC' : 'Tatkal non-AC')
      : 'General (60 days ahead)';
  return (
    plan: (
      eligible: nowMicros < search,
      loginMicros: openingMicros - 120000000,
      searchMicros: search,
    ),
    label: label,
  );
}

const _ac = {'1A', '2A', '3A', '3E', 'CC', 'EC', 'EA', 'EV', 'VC'};

// R6312 only. UTC is a reproducible civil-date fixture, not a device timezone.
// The quota is the internal argument after normalization by the caller.
DateTime fixtureOpening(DateTime date, String quota, String classCode) {
  final short = quota == 'TATKAL' || quota == 'PREMIUM_TATKAL';
  final midnight = DateTime.utc(date.year, date.month, date.day);
  final day = midnight.subtract(Duration(days: short ? 1 : 60));
  final hour = short ? (_ac.contains(classCode) ? 10 : 11) : 8;
  return day.add(Duration(hours: hour));
}
