// Offline projection. Inputs and trace contain synthetic values only.
// The host supplies session replies. No browser code or device storage here.
import 'runner_events.dart';

typedef HistoryIntent = ({String status, String pnr});

class RunnerResults {
  RunnerResults(
    this.runner, {
    required this.success,
    required this.marked,
    required this.pending,
    required this.timers,
  });
  final RunnerEvents runner;
  bool success, marked, pending;
  // Optional non-null receiver fields +53, +57, +7b (hex).
  final Set<int> timers;
  ({String status, String reason})? paymentNotice;
  final trace = <List<Object>>[];

  // R16576. Generation and success are rechecked after await, active is not.
  Future<HistoryIntent?> poll(
    int epoch,
    Future<Object?> Function()? query,
  ) async {
    if (runner.generation != epoch || !runner.active || success) {
      trace.add(['cleanup', 0]);
      return null;
    }
    if (!runner.paymentStarted && runner.stage < 4) return null;
    var value = '';
    try {
      if (query != null) trace.add(['query']);
      final reply = query?.call();
      trace.add(['await']);
      value = (await reply)?.toString().replaceAll('"', '').trim() ?? '';
    } catch (_) {
      // The catch landing pad loads the empty string.
      value = '';
    }
    if (runner.generation != epoch || success) return null;
    trace.add(['check', value]);
    if (!RegExp(r'^[0-9]{10}$').hasMatch(value)) return null;
    return callback(epoch, 'SUCCESS:$value');
  }

  // R10612
  HistoryIntent? timeout(int epoch) {
    if (!runner.attached || runner.generation != epoch || success || !pending)
      return null;
    return projectFinish('PAYMENT_PENDING', '');
  }

  // R6232 with +b3 null. R6233/6234 use a modeled R9 callback.
  HistoryIntent? callback(int epoch, String message) {
    trace.add(['callback', message]);
    if (epoch != runner.generation) return null;
    final i = message.indexOf(':');
    final status = i < 0 ? message : message.substring(0, i);
    if (status == 'SUCCESS') {
      if (success) return null;
      return projectFinish(status, i < 0 ? '' : message.substring(i + 1));
    }
    if (!marked) {
      marked = true;
      final reason =
          const {
            'CANCELLED': 'Payment was cancelled',
            'PAYMENT_FAILED': 'Payment failed',
            'TIMEOUT': 'No ticket confirmation yet',
          }[status] ??
          'Booking did not complete';
      trace.add(['notice', '⚠️ $reason']);
      trace.add(['payment', status, reason]);
      if (runner.attached) {
        trace.add(['R16577']);
        paymentNotice = (status: status, reason: reason);
        trace.add(['shown']);
      }
    }
    return null;
  }

  // R6235 to R6248, then R16581 through entry to R16582.
  HistoryIntent? projectFinish(String status, String value) {
    trace.add(['finish', status, value]);
    marked = true;
    void clean(int id) {
      if (timers.contains(id)) trace.add(['cleanup', id]);
    }

    clean(1);
    if (pending) {
      trace.add(['paymentDone']);
      pending = false;
    }
    if (status == 'SUCCESS') success = true;
    clean(2);
    clean(3);
    if (!runner.attached) {
      trace.add(['guard']);
      return null;
    }
    final pnr = status == 'SUCCESS' ? value : '';
    trace.addAll([
      ['history', status, pnr],
      ['read'],
      ['append'],
      ['save'],
    ]);
    return (status: status, pnr: pnr);
  }
}
