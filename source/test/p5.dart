import 'dart:convert';
import 'dart:io';

import '../lib/platform_replay.dart';
import 'p3.dart' show runSlots, pnrSlots, instanceSlots;

int checked = 0;
void equal(Object? actual, Object? expected, String label) {
  if (jsonEncode(actual) != jsonEncode(expected)) {
    throw StateError('$label case $checked expected $expected, got $actual');
  }
}

void main() {
  final cases =
      jsonDecode(File('test/fixtures/p5.json').readAsStringSync()) as List;
  for (final row in cases) {
    final int id = row[0];
    final List args = row[1];
    final response = row[2];
    final api = response is Map
        ? PlatformReplay(fault: ReplyFault(response['fault']))
        : PlatformReplay(reply: response);
    Object? value;
    try {
      switch (id) {
        case 5807:
          api.keepScreenOn(args[0], args[1]);
        case 16594:
          api.paymentDone();
        case 16847:
          value = api.imageAction(
            args[0],
            (args[1] as List).cast<int>(),
            args[2],
          );
        case 16848:
          value = api.launchIntent(args[0]);
        case 17514:
          value = api.installationResult(args[0]);
        case 17065:
          value = runSlots(api.fullRun(args[0], args[1]));
        case 17069:
          value = api.ntes(args[0], (args[1] as Map).cast<String, String>());
        case 17073:
          value = api.instances(args[0]).map(instanceSlots).toList();
        case 17085:
          value = pnrSlots(api.pnr(args[0]));
        default:
          throw StateError('Unknown region $id');
      }
    } on RailFailure catch (error) {
      value = {'error': error.message};
    }
    equal(api.calls.single.toJson(), row[3], 'R$id message');
    equal(value, row[4], 'R$id result');
    checked++;
  }
  if (checked != 378) throw StateError('Missing comparison cases');
  print('PASS $checked message and result pairs');
}
