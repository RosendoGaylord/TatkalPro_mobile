import 'dart:convert';
import 'dart:io';

import '../lib/lookup_trace.dart';

void _expect(bool cond, String msg) {
  if (!cond) throw StateError('FAIL: $msg');
}

void main(List<String> args) {
  var checks = 0;

  // 1. Direct R6775 registers R20; R6774 (forwarding false via PP[9125]) skips R20.
  final viaDirect = lookupTrace(
    direct: true,
    cached: true,
    present: true,
    staticBit: true,
    missingOwner: false,
  );
  final via6774 = lookupTrace(
    direct: false,
    cached: true,
    present: true,
    staticBit: true,
    missingOwner: false,
  );
  _expect(viaDirect.contains('R20') && !viaDirect.contains(6774), 'direct R6775 calls R20');
  _expect(via6774.first == 6774 && !via6774.contains('R20'), 'R6774 skips R20');
  checks += 2;

  // 2. Missing owner halts at guard after 6776 without toggling flag or caching.
  for (final d in <bool>[false, true]) {
    for (final c in <bool>[false, true]) {
      final ev = lookupTrace(
        direct: d,
        cached: c,
        present: false,
        staticBit: false,
        missingOwner: true,
      );
      _expect(ev.last == 'guard' && !ev.contains('cache'), 'missing owner guard d=$d c=$c');
      _expect(
        !ev.any((e) => e is List && e.isNotEmpty && e.first == 'flag'),
        'missing owner never toggles flag d=$d c=$c',
      );
      checks += 2;
    }
  }

  // 3. Cold vs warm caching & flag ordering: owner+0x4b goes false -> true.
  final coldPresent = lookupTrace(
    direct: false,
    cached: false,
    present: true,
    staticBit: false,
    missingOwner: false,
  );
  final warmPresent = lookupTrace(
    direct: false,
    cached: true,
    present: true,
    staticBit: false,
    missingOwner: false,
  );
  _expect(
    coldPresent.contains(6777) && coldPresent.contains('dispatch') && coldPresent.contains('cache'),
    'cold present builds closure, dispatches, and caches',
  );
  _expect(
    !warmPresent.contains(6777) && !warmPresent.contains('dispatch') && !warmPresent.contains('cache'),
    'warm present skips closure rebuild and cache write',
  );
  final flagOff = coldPresent.indexWhere((e) => e is List && e[0] == 'flag' && e[1] == false);
  final flagOn = coldPresent.indexWhere((e) => e is List && e[0] == 'flag' && e[1] == true);
  final cacheIdx = coldPresent.indexOf('cache');
  _expect(flagOff >= 0 && flagOff < cacheIdx && cacheIdx < flagOn, 'flag false -> cache -> flag true');
  checks += 3;

  // 4. staticBit / present controls nullCheck emission.
  final nonStrictNull = lookupTrace(
    direct: false,
    cached: true,
    present: false,
    staticBit: false,
    missingOwner: false,
  );
  final strictNull = lookupTrace(
    direct: false,
    cached: true,
    present: false,
    staticBit: true,
    missingOwner: false,
  );
  _expect(nonStrictNull.contains('nullCheck') && nonStrictNull.last == 'null', 'non-strict nullCheck');
  _expect(!strictNull.contains('nullCheck') && strictNull.last == 'null', 'strict skips nullCheck');
  checks += 2;

  // 5. Optional private differential replay against supplied cases.json (20 unique cases).
  var replay = 0;
  if (args.isNotEmpty) {
    final rows = jsonDecode(File(args.first).readAsStringSync()) as List;
    final seen = <String>{};
    for (final r in rows) {
      final actual = lookupTrace(
        direct: r[0] as bool,
        cached: r[1] as bool,
        present: r[2] as bool,
        staticBit: r[3] as bool,
        missingOwner: r[4] as bool,
      );
      _expect(
        seen.add(jsonEncode(r.sublist(0, 5))) && jsonEncode(actual) == jsonEncode(r[5]),
        'replay mismatch $r',
      );
      replay++;
    }
    _expect(seen.length == 20, '20 unique replay cases');
  }

  print(
    'PASS $checks synthetic P12-B8 lookupTrace checks'
    '${replay > 0 ? ' + $replay private replay cases' : ''}',
  );
}
