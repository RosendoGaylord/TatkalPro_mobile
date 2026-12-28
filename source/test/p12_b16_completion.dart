import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../lib/runner_events.dart';
import '../lib/runner_results.dart';
import '../lib/runner_completion.dart';

void check(bool v, String msg) {
  if (!v) throw StateError(msg);
}

RunnerEvents state() =>
    RunnerEvents(active: true, attached: true, site: 'NEW', stage: 4);
RunnerResults results(RunnerEvents s) =>
    RunnerResults(s, success: false, marked: false, pending: true, timers: {});
Future<void> main(List<String> args) async {
  final s = state();
  final r = results(s);
  final reply = Completer<void>();
  final browser = await RunnerReplay.create(
    s,
    sid: 16,
    labInvoke: (method, data) async {
      if (method == 'frameMode') {
        check(s.active && s.stage == 6, 'call before closure');
        await reply.future;
      }
      return null;
    },
  );
  final c = RunnerCompletion(r);
  await browser.incoming(99, 'pageFinished', 'paymentoptions');
  check(s.stage == 4, 'wrong session');
  await browser.incoming(16, 'pageFinished', 'paymentoptions');
  check(s.stage == 5, 'correct session');
  c.apply(
    r.callback(0, 'TIMEOUT'),
    timer: false,
    lazy: false,
    resetFrames: browser.resetFrames,
  );
  check(
    s.active && r.paymentNotice?.status == 'TIMEOUT' && c.effects.isEmpty,
    'nonterminal',
  );
  c.apply(
    await r.poll(0, () async => '0000000001'),
    timer: true,
    lazy: true,
    resetFrames: browser.resetFrames,
  );
  check(
    !s.active &&
        r.paymentNotice == null &&
        c.status == 'SUCCESS' &&
        c.pnr == '0000000001' &&
        !reply.isCompleted,
    'sync commit',
  );
  reply.complete();
  await c.frameReply;
  await browser.dispose();
  check(
    browser.methods.where((v) => v == 'frameMode').length == 1 &&
        browser.methods.last == 'dispose',
    'lifecycle',
  );
  final t = results(state());
  final pending = RunnerCompletion(t);
  pending.apply(t.timeout(0), timer: false, lazy: false);
  check(
    !t.runner.active && !t.success && pending.status == 'PAYMENT_PENDING',
    'timeout',
  );
  check(await t.poll(0, () async => '0000000001') == null, 'new poll blocked');
  pending.apply(t.callback(0, 'SUCCESS:late'), timer: false, lazy: false);
  check(pending.pnr == 'late' && t.runner.stage == 6, 'late callback');
  print(
    'PASS synthetic Gecko routing, pending, late success, deferred frame reply and disposal',
  );
  if (args.isEmpty) return;
  final cases = jsonDecode(File(args.single).readAsStringSync()) as List;
  check(cases.length == 768, 'count');
  var seen = 0;
  for (final [status, mask, trace, flags] in cases.cast<List>()) {
    bool bit(int n) => (mask & n) != 0;
    final s = state()..attached = bit(1);
    final r = results(s)
      ..pending = bit(4)
      ..success = bit(64)
      ..paymentNotice = (status: 'fixture', reason: 'fixture');
    final c = RunnerCompletion(r);
    final v = r.projectFinish(status, bit(32) ? '0000000001' : '');
    c.apply(
      v,
      timer: bit(8),
      lazy: bit(16),
      resetFrames: bit(2) ? () async {} : null,
    );
    final projected = <Object>[
      for (final row in r.trace)
        if (['history', 'append', 'guard', 'paymentDone'].contains(row.first))
          row.length == 1 ? row.first : row,
      ...c.effects,
    ];
    final actual = [
      s.active,
      s.stage,
      c.pnr,
      c.status,
      r.paymentNotice != null,
      r.success,
      r.pending,
    ];
    check(
      jsonEncode([projected, actual]) == jsonEncode([trace, flags]),
      'R6235 $status $mask',
    );
    seen++;
  }
  print('PASS $seen completion and final receiver state projections');
}
