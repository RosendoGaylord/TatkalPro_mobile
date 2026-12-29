import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'gecko_surface.dart';
import 'runner_events.dart';
import 'runner_prompt.dart';
import 'runner_results.dart';
import 'runner_completion.dart';
import 'runner_clock.dart';
import 'fixture_clock.dart';

void main() => runApp(const MaterialApp(home: RunnerLab()));

class RunnerLab extends StatefulWidget {
  const RunnerLab({super.key});
  @override
  State<RunnerLab> createState() => _RunnerLabState();
}

class _RunnerLabState extends State<RunnerLab> {
  static const channel = MethodChannel('recovery/runner14');
  static const sid = 14;
  final state = RunnerEvents(
    active: true,
    attached: true,
    site: 'NEW',
    stage: 0,
  );
  RunnerReplay? runner;
  late final results = RunnerResults(
    state,
    success: false,
    marked: false,
    pending: true,
    timers: {},
  );
  late final completion = RunnerCompletion(results);
  final time = FixtureClock();
  late final clock = RunnerClock(
    completion,
    schedule: time.add,
    sample: () async => '0000000001',
    resetFrames: () => runner!.resetFrames(),
  );
  bool paymentPage = false;
  bool busy = false;
  Future<void> simulate(RunnerReplay r, String action) async {
    if (!paymentPage || busy || !state.active) return;
    setState(() {
      busy = true;
    });
    try {
      switch (action) {
        case 'Sample success':
          clock.armPoll();
          await time.advance(RunnerClock.pollInterval.inMilliseconds);
        case 'Sample pending':
          clock.lifecycle(resumed: true);
          await time.advance(RunnerClock.grace.inMilliseconds);
        case 'Sample failure':
          await r.incoming(
            sid,
            'channel',
            'PAYMENT_FAILED',
            channel: 'PnrBridge',
          );
        default:
          throw ArgumentError(action);
      }
      if (!mounted) return;
      setState(() {
        report =
            completion.status ?? results.paymentNotice?.reason ?? 'Ignored';
      });
      await completion.frameReply;
    } finally {
      if (mounted)
        setState(() {
          busy = false;
        });
    }
  }

  int step = -1;
  final elapsed = Stopwatch();
  Timer? tick;
  static const names = ['Trains', 'Passengers', 'Review', 'Payment'];
  void track(int index) {
    if (!elapsed.isRunning) {
      elapsed.start();
      tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
    setState(() {
      step = index;
    });
    unawaited(runner!.fixture(index));
  }

  String report = 'Starting local GeckoView';
  @override
  void initState() {
    super.initState();
    channel.setMethodCallHandler(receive);
    unawaited(start());
  }

  Future<void> start() async {
    try {
      final replay = await RunnerReplay.create(
        state,
        sid: sid,
        labInvoke: (method, args) async {
          if (method == 'frameMode')
            return null; // No WebExtension in the local lab.
          return channel.invokeMethod<Object?>(method, args);
        },
      );
      if (!mounted) {
        await replay.dispose();
        return;
      }
      setState(() {
        runner = replay;
        replay.bindPnr(clock.pnrMessage);
        report = 'Session created';
      });
    } catch (e) {
      if (mounted)
        setState(() {
          report = 'Session failed: ${e.runtimeType}';
        });
    }
  }

  Future<void> receive(MethodCall call) async {
    final args = call.arguments as Map;
    if (args['sid'] != sid || runner == null) return;
    if (call.method == 'pageStarted' || call.method == 'pageFinished') {
      await runner!.incoming(sid, call.method, args['url'] as String);
    }
    if (mounted)
      setState(() {
        report = call.method;
        paymentPage =
            call.method == 'pageFinished' && args['url'] == 'paymentoptions';
      });
  }

  @override
  void dispose() {
    tick?.cancel();
    clock.cancel();
    state.attached = false;
    channel.setMethodCallHandler(null);
    unawaited(runner?.dispose());
    super.dispose();
  }

  Future<void> confirm(RunnerReplay r) async {
    final prompt = r.prompt;
    await r.confirm(
      () => showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(RunnerStopPrompt.title),
          content: Text(prompt.message),
          actions: [
            for (var i = 0; i < 2; i++)
              TextButton(
                onPressed: () =>
                    prompt.press(i, (v) => Navigator.of(ctx).pop(v)),
                child: Text(RunnerStopPrompt.actions[i]),
              ),
          ],
        ),
      ),
      statusKind: 0,
      has4f: false,
      flag4b: false,
      flag47: false,
    );
    if (!state.active) {
      tick?.cancel();
      elapsed.stop();
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final r = runner;
    return Scaffold(
      appBar: AppBar(title: const Text('Booking agent')),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xff0d1f41), Color(0xff1d55cc)],
                ),
              ),
              child: Column(
                children: [
                  Text(
                    'Offline · ${!state.active
                        ? "Stopped"
                        : step < 0
                        ? "Ready"
                        : names[step]} · ${elapsed.elapsed.inMinutes}:${(elapsed.elapsed.inSeconds % 60).toString().padLeft(2, "0")}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (step >= 0)
                    LinearProgressIndicator(
                      value: (step + 1) / 4,
                      color: Colors.amber,
                      backgroundColor: Colors.white24,
                    ),
                  Text(
                    report,
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ColoredBox(
                color: const Color(0xff1e1e22),
                child: SizedBox.expand(
                  child: r == null
                      ? Center(
                          child: Text(
                            report,
                            style: const TextStyle(color: Colors.white),
                          ),
                        )
                      : RecoveredGeckoSurface(
                          sid: sid,
                          nativeReady: true,
                          fallback: const Text('Android required'),
                        ),
                ),
              ),
            ),
            if (r != null) ...[
              if (paymentPage && state.active)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final action in const [
                        'Sample failure',
                        'Sample pending',
                        'Sample success',
                      ])
                        TextButton(
                          onPressed: busy ? null : () => simulate(r, action),
                          child: Text(action),
                        ),
                    ],
                  ),
                ),
              if (step >= 0 && state.active)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (i, t) in names.indexed)
                        TextButton(onPressed: () => track(i), child: Text(t)),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: r.back,
                      icon: const Icon(Icons.arrow_back),
                    ),
                    IconButton(
                      onPressed: r.reload,
                      icon: const Icon(Icons.refresh),
                    ),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: state.active && step >= 0
                              ? Colors.red
                              : Colors.amber,
                          foregroundColor: state.active && step >= 0
                              ? Colors.white
                              : Colors.black,
                        ),
                        onPressed: busy
                            ? null
                            : () {
                                if (!state.active) {
                                  Navigator.pop(context);
                                } else if (step < 0) {
                                  track(0);
                                } else {
                                  confirm(r);
                                }
                              },
                        child: Text(
                          !state.active
                              ? 'Return home'
                              : step < 0
                              ? '⚡ Start offline preview'
                              : 'Stop',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
