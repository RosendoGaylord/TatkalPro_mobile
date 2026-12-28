import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'gecko_surface.dart';
import 'runner_events.dart';
import 'runner_prompt.dart';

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
      });
  }

  @override
  void dispose() {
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
