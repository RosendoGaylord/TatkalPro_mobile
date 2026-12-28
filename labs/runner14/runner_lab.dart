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
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final r = runner;
    return Scaffold(
      appBar: AppBar(title: const Text('Offline runner lab')),
      body: SafeArea(
        child: Column(
          children: [
            Text(
              '$report · stage ${state.stage} · ${state.active ? "active" : "stopped"}',
            ),
            if (r != null) ...[
              Expanded(
                child: RecoveredGeckoSurface(
                  sid: sid,
                  nativeReady: true,
                  fallback: const Text('Android required'),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
                    children: [
                      if (paymentPage && state.active)
                        for (final action in const [
                          'Sample failure',
                          'Sample pending',
                          'Sample success',
                        ])
                          TextButton(
                            onPressed: busy ? null : () => simulate(r, action),
                            child: Text(action),
                          ),
                      for (final (index, title) in [
                        'Trains',
                        'Passengers',
                        'Review',
                        'Payment',
                      ].indexed)
                        TextButton(
                          onPressed: () => r.fixture(index),
                          child: Text(title),
                        ),
                      TextButton(onPressed: r.back, child: const Text('Back')),
                      TextButton(
                        onPressed: r.reload,
                        child: const Text('Reload'),
                      ),
                      TextButton(
                        onPressed: state.active ? () => confirm(r) : null,
                        child: const Text('Stop'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
