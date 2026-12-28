// Offline scheduling seam. No real timers, page scripts or device calls.
import 'runner_results.dart';
import 'runner_completion.dart';

typedef Cancel = void Function();
typedef Schedule = Cancel Function(
  Duration delay,
  bool repeats,
  Future<void> Function() fire,
);

class RunnerClock {
  RunnerClock(
    this.completion, {
    required this.schedule,
    required this.sample,
    this.resetFrames,
  });
  final RunnerCompletion completion;
  RunnerResults get results => completion.results;
  final Schedule schedule;
  final Future<Object?> Function()? sample;
  final Future<void> Function()? resetFrames;
  final trace = <List<Object>>[];
  static const pollInterval = Duration(seconds: 2);
  static const grace = Duration(minutes: 4);
  int _pollKey = 0, _timeoutKey = 0;
  void _timer(Duration duration, bool repeats, int epoch) {
    trace.add([
      'timer',
      duration.inMilliseconds,
      repeats,
      epoch,
      epoch < -1073741824 || epoch > 1073741823,
    ]);
  }

  // R6867 observed subset, then R6231. Caller owns pending field +4f.
  void begin() {
    final r = results.runner;
    r.active = true;
    r.paymentStarted = false;
    results.marked = false;
    r.generation++;
    r.stage = 0;
    results.paymentNotice = null;
    completion.pnr = null;
    completion.status = '';
    trace.add(['R196']);
    r.flagA3 = false;
    results.success = false;
  }

  Cancel? _poll, _timeout;
  void cancel() {
    _poll?.call();
    _timeout?.call();
    _poll = null;
    _timeout = null;
    _pollKey++;
    _timeoutKey++;
  }

  void pnrMessage(String message) {
    final runner = results.runner;
    if (runner.active) _finish(results.callback(runner.generation, message));
  }

  void _finish(HistoryIntent? v) {
    if (v == null) return;
    cancel();
    completion.apply(v, timer: false, lazy: false, resetFrames: resetFrames);
  }

  // +57 and +7b are distinct timer fields. Retain cancelled field presence.
  void armPoll() {
    final epoch = results.runner.generation;
    if (results.timers.contains(2)) trace.add(['cancel', 87]);
    if (results.timers.contains(3)) trace.add(['cancel', 123]);
    final key = ++_pollKey;
    results.timers.add(2);
    _timer(pollInterval, true, epoch);
    _poll?.call();
    _poll = schedule(pollInterval, true, () async {
      if (key != _pollKey) return;
      final r = results.runner;
      if (!r.active || r.generation != epoch || results.success) {
        _poll?.call();
        _poll = null;
        _pollKey++;
        trace.add(['cancel', 87]);
        return;
      }
      // Once a tick is in flight the original post-await conditions apply.
      _finish(await results.poll(epoch, sample));
    });
  }

  // R10611 -> R6944 -> R6926. Dispatch is recorded by pool ID only.
  void lifecycle({required bool resumed}) {
    final r = results.runner;
    if (!resumed || !results.pending || !r.active || results.success) return;
    final epoch = r.generation;
    trace.add(['notice', 15155]);
    if (!r.attached) {
      trace.add(['guard']);
      return;
    }
    results.paymentNotice = null;
    results.marked = false;
    trace.add(['notice', 15072]);
    trace.add(['dispatch', r.site == 'NEW' ? 14939 : 14746]);
    if (results.timers.contains(1)) trace.add(['cancel', 83]);
    final key = ++_timeoutKey;
    results.timers.add(1);
    _timer(grace, false, epoch);
    _timeout?.call();
    _timeout = schedule(grace, false, () async {
      if (key != _timeoutKey) return;
      _timeoutKey++;
      _finish(results.timeout(epoch));
    });
  }
}
