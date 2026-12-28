import 'dart:convert';
import 'dart:io';

import '../lib/settings.dart';
import '../lib/state_defaults.dart';

void _expect(bool cond, String msg) {
  if (!cond) throw StateError('FAIL: $msg');
}

void main(List<String> args) {
  var checks = 0;

  // 1. Verified pool defaults and tagged cfg slot mapping (R14921).
  _expect(poolDefaults.length == 8, '8 poolDefaults entries');
  _expect(poolDefaults[31] == '', 'PP[31] empty string');
  _expect(poolDefaults[1798] == '3A', 'PP[1798] 3A');
  _expect(poolDefaults[1802] == 'TATKAL', 'PP[1802] TATKAL');
  _expect(poolDefaults[1809] == 'CREDIT_CARD', 'PP[1809] CREDIT_CARD');
  _expect(poolDefaults[1831] == 'OLD', 'PP[1831] OLD');
  _expect(poolDefaults[1854] == 'IRCTC', 'PP[1854] IRCTC');
  _expect(poolDefaults[1840] == 'APP', 'PP[1840] APP');
  _expect(poolDefaults[1843] == 'auto', 'PP[1843] auto');
  _expect(defaultPoolSlots.length == 7, '7 non-empty defaultPoolSlots');
  _expect(defaultPoolSlots[0x1f] == 1798, 'cl slot +0x1f');
  _expect(defaultPoolSlots[0x23] == 1802, 'q slot +0x23');
  _expect(defaultPoolSlots[0x2b] == 1809, 'pm slot +0x2b');
  _expect(defaultPoolSlots[0x47] == 1831, 'wv slot +0x47');
  _expect(defaultPoolSlots[0x4b] == 1854, 'bv slot +0x4b');
  _expect(defaultPoolSlots[0x53] == 1840, 'um slot +0x53');
  _expect(defaultPoolSlots[0x57] == 1843, 'md slot +0x57');
  checks += 17;

  // 2. Site check matches exact 'NEW' only; constructor default is 'OLD'.
  _expect(originalWv == 'OLD', 'originalWv is OLD');
  _expect(matchesNewSite('NEW'), 'matches NEW');
  for (final bad in <String>['new', 'NEW ', ' NEW', '', 'OLD', 'old']) {
    _expect(!matchesNewSite(bad), 'rejects $bad');
  }
  checks += 8;

  // 3. Constructor traces: 28 writes (preinitialized) and 29 entries (lazy).
  final eager = constructorTrace(lazy: false);
  final lazy = constructorTrace(lazy: true);
  _expect(eager.length == 28 && !eager.contains('lazy'), 'eager 28 writes');
  _expect(lazy.length == 29 && lazy.contains('lazy'), 'lazy 29 entries');
  _expect(
    jsonEncode(eager[21]) == '["cfg",91,8,10]',
    'cfg+0x5b sd unboxed int64 = 10',
  );
  _expect(
    jsonEncode(eager[22]) == '["cfg",99,4,"list"]',
    'cfg+0x63 pax empty list',
  );
  _expect(
    jsonEncode(eager[18]) == '["cfg",79,4,false]',
    'cfg+0x4f wf false',
  );
  _expect(
    jsonEncode(eager[16]) == '["cfg",71,4,"PP1831"]',
    'settings+0x47 wv PP[1831]',
  );
  _expect(
    jsonEncode(eager[23]) == '["owner",39,4,"cfg"]',
    'owner+0x27 holds cfg pointer',
  );
  // owner+0x47 is NOT written by R14920 constructor trace.
  _expect(
    !eager.any((e) => e is List && e[0] == 'owner' && e[1] == 0x47),
    'constructor does not write owner+0x47',
  );
  checks += 8;

  // 4. Compare constructor defaults (R14921) against AppSettings.fromMap({}).
  final empty = AppSettings.fromMap({});
  _expect(empty.u == '' && empty.p == '', 'fromMap empty creds');
  _expect(empty.from == '' && empty.to == '', 'fromMap empty stations');
  _expect(empty.dd == '' && empty.train == '', 'fromMap empty dd/tr');
  _expect(empty.travelClass == '3A', 'fromMap cl=3A matches R14921');
  _expect(empty.quota == 'TATKAL', 'fromMap q=TATKAL matches R14921');
  _expect(empty.mo == '', 'fromMap mo="" matches R14921');
  _expect(empty.pm == 'CREDIT_CARD', 'fromMap pm=CREDIT_CARD matches R14921');
  _expect(empty.wv == originalWv, 'fromMap wv=OLD matches R14921');
  _expect(empty.bv == 'IRCTC', 'fromMap bv=IRCTC matches R14921');
  _expect(empty.wf == false, 'fromMap wf=false matches R14921');
  _expect(empty.um == 'APP', 'fromMap um=APP matches R14921 when ui empty');
  _expect(empty.mode == 'auto', 'fromMap md=auto matches R14921');
  _expect(empty.sd == 10, 'fromMap sd=10 matches R14921');
  _expect(empty.passengers.isEmpty, 'fromMap pax=[] matches R14921');
  // Conditional divergence: fromMap derives um='ID' when ui is non-empty,
  // whereas R14921 unconditionally defaults cfg+0x53 to PP[1840] ('APP').
  final withUi = AppSettings.fromMap({'ui': 'user@upi'});
  _expect(withUi.um == 'ID', 'fromMap um conditional ID on non-empty ui');
  // fromMap forces bv='IRCTC' even if map provides another value.
  final withBv = AppSettings.fromMap({'bv': 'OTHER'});
  _expect(withBv.bv == 'IRCTC', 'fromMap hardcodes bv=IRCTC');
  // fromMap treats any non-'manual' md as 'auto' and clamps sd to -60..59.
  final withBounds = AppSettings.fromMap({'md': 'other', 'sd': 99});
  _expect(withBounds.mode == 'auto' && withBounds.sd == 59, 'fromMap md/sd rules');
  checks += 17;

  // 5. Optional private differential replay against supplied cases.json.
  var replayRefs = 0;
  var replayRegions = 0;
  var replayRuns = 0;
  if (args.isNotEmpty) {
    final data = jsonDecode(File(args.first).readAsStringSync()) as Map;
    final refs = data['refs'] as List;
    _expect(
      jsonEncode(data['typePath']) == '[28459,24869,1515,"Sxa","aUg"]',
      'PP[1105] typePath mismatch',
    );
    replayRefs = refs.length;
    replayRegions = refs.map((r) => (r as List)[0]).toSet().length;
    _expect(replayRefs == 42 && replayRegions == 37, '42 refs across 37 regions');
    final runs = data['runs'] as List;
    for (int i = 0; i < 2; i++) {
      _expect(
        jsonEncode(runs[i]) == jsonEncode(constructorTrace(lazy: i == 1)),
        'constructor trace mismatch $i',
      );
      replayRuns++;
    }
  }

  print(
    'PASS $checks synthetic P12-B9 state_defaults checks'
    '${replayRuns > 0 ? ' + $replayRuns constructor traces, $replayRefs refs/$replayRegions regions' : ''}',
  );
}
