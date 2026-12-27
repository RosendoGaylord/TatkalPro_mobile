import 'dart:convert';
import 'dart:io';

import '../lib/runner_paths.dart';

void _expect(bool cond, String msg) {
  if (!cond) throw StateError('FAIL: $msg');
}

void main(List<String> args) {
  var checks = 0;

  // R6924 & R6927 direct writes
  _expect(jsonEncode(runnerPath(6924, matchesNew: false, has0f: false, has6f: false, flag1f: false)) ==
      jsonEncode([['write', 115, true]]), 'R6924');
  _expect(jsonEncode(runnerPath(6927, matchesNew: false, has0f: false, has6f: false, flag1f: false)) ==
      jsonEncode([['write', 111, null]]), 'R6927');
  checks += 2;

  // R6926 guard: callback 15051 ONLY when both has0f and has6f
  _expect(runnerPath(6926, matchesNew: false, has0f: false, has6f: false, flag1f: true).isEmpty, '6926 FF');
  _expect(runnerPath(6926, matchesNew: false, has0f: false, has6f: true, flag1f: true).isEmpty, '6926 FT');
  _expect(runnerPath(6926, matchesNew: false, has0f: true, has6f: false, flag1f: true).isEmpty, '6926 TF');
  _expect(jsonEncode(runnerPath(6926, matchesNew: false, has0f: true, has6f: true, flag1f: false)) ==
      jsonEncode([['callback', 15051]]), '6926 TT');
  checks += 4;

  // R6932 & R6933 flag1f guards
  _expect(runnerPath(6932, matchesNew: false, has0f: true, has6f: true, flag1f: false).isEmpty, '6932 off');
  _expect(jsonEncode(runnerPath(6932, matchesNew: false, has0f: false, has6f: false, flag1f: true)) ==
      jsonEncode([[16792, 14746]]), '6932 on');
  _expect(runnerPath(6933, matchesNew: false, has0f: true, has6f: true, flag1f: false).isEmpty, '6933 off');
  _expect(jsonEncode(runnerPath(6933, matchesNew: false, has0f: false, has6f: false, flag1f: true)) ==
      jsonEncode([[16792, 14939]]), '6933 on');
  checks += 4;

  // R6938 callback + single 16792
  _expect(jsonEncode(runnerPath(6938, matchesNew: false, has0f: false, has6f: false, flag1f: false)) ==
      jsonEncode([['callback', 15063], [16792, 15064]]), '6938');
  checks++;

  // R6930 & R6943 null_guard early stop (no fallthrough to 6775)
  for (final e in [6930, 6943]) {
    final ev = runnerPath(e, matchesNew: true, has0f: false, has6f: true, flag1f: true);
    _expect(jsonEncode(ev) == jsonEncode([['null_guard']]), '$e null_guard');
    checks++;
  }

  // R6930 NEW vs non-NEW branch order (no fallthrough, 0x23 write ONLY when !matchesNew)
  final r30Old = runnerPath(6930, matchesNew: false, has0f: true, has6f: true, flag1f: false);
  final r30New = runnerPath(6930, matchesNew: true, has0f: true, has6f: false, flag1f: false);
  _expect(r30Old.any((x) => x[0] == 'write' && x[1] == 35 && x[2] == 14728), '6930 !NEW writes 0x23');
  _expect(r30Old.last[0] == 'defer' && r30Old.last[1] == 15056, '6930 !NEW defers 15056');
  _expect(!r30New.any((x) => x[0] == 'write' && x[1] == 35), '6930 NEW omits 0x23');
  _expect(r30New.last[0] == 'defer' && r30New.last[1] == 15055, '6930 NEW defers 15055');
  checks += 4;

  // Unknown entry throws UnsupportedError
  var threw = false;
  try {
    runnerPath(99999, matchesNew: false, has0f: false, has6f: false, flag1f: false);
  } on UnsupportedError {
    threw = true;
  }
  _expect(threw, 'unknown entry throws');
  checks++;

  // Optional replay against private cases.json (21 cases)
  var replay = 0;
  if (args.isNotEmpty) {
    final cases = jsonDecode(File(args.first).readAsStringSync()) as List;
    final seen = <String>{};
    for (final row in cases) {
      final ev = runnerPath(row[0] as int, matchesNew: row[1] as bool, has0f: row[2] as bool, has6f: row[3] as bool, flag1f: row[4] as bool);
      _expect(jsonEncode(ev) == jsonEncode(row[5]) && seen.add(jsonEncode(row.take(5).toList())), 'replay ${row[0]}');
      replay++;
    }
    _expect(seen.length == 21, '21 unique cases');
  }

  print('PASS $checks synthetic P12-B7 runnerPath checks${replay > 0 ? ' + $replay private replay cases' : ''}');
}
