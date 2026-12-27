// Emit only synthetic inputs for the JVM trace harness. Does no platform IO.
import 'dart:convert';
import 'dart:io';

import '../lib/platform_replay.dart';

String encode(String value) => base64Encode(utf8.encode(value));
void main() {
  final cases =
      jsonDecode(File('test/fixtures/p5.json').readAsStringSync()) as List;
  for (final row in cases) {
    final List args = row[1];
    final api = PlatformReplay(reply: '{}');
    try {
      switch (row[0]) {
        case 5807:
          api.keepScreenOn(args[0], args[1]);
        case 16847:
          api.imageAction(args[0], (args[1] as List).cast<int>(), args[2]);
        case 17065:
          api.fullRun(args[0], args[1]);
        case 17069:
          api.ntes(args[0], (args[1] as Map).cast<String, String>());
        case 17073:
          api.instances(args[0]);
        case 17085:
          api.pnr(args[0]);
        default:
          continue;
      }
    } on RailFailure {
      // Empty synthetic object has no running details.
      if (row[0] != 17065) rethrow;
    }
    final c = api.calls.single;
    final fields = c.arguments!;
    final values = switch (c.method) {
      'keepScreenOn' => [fields['on'].toString()],
      'imageAction' => [
        encode(fields['action'] as String),
        encode(fields['name'] as String),
        base64Encode(fields['bytes'] as List<int>),
      ],
      'pnr' => [encode(fields['pnr'] as String)],
      'ntes' => [encode(fields['q'] as String)],
      _ => throw StateError(c.method),
    };
    stdout.writeln([c.channel, c.method, ...values].join('\t'));
  }
}
