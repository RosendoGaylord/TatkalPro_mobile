import 'dart:io';
import 'dart:convert';

import '../lib/local_models.dart';
import '../lib/settings.dart';
import '../lib/rail_data.dart';
import '../lib/recovered.dart' show TrainCache;
import 'models.dart' show Memory;

List<dynamic> stopSlots(TrainStop s) => [
  s.code,
  s.name,
  s.scheduledArrival,
  s.scheduledDeparture,
  s.expectedArrival,
  s.expectedDeparture,
  s.platform,
  s.coachPosition,
  s.arrivalDelay,
  s.departureDelay,
  s.distance,
  s.arrived,
  s.departed,
];
List<dynamic> runSlots(TrainRun s) => [
  s.number,
  s.name,
  s.source,
  s.sourceName,
  s.destination,
  s.destinationName,
  s.lastStation,
  s.nextStation,
  s.event,
  s.update,
  s.updateTime,
  s.coachPosition,
  s.delay,
  s.distance,
  s.arrived,
  s.stops.map(stopSlots).toList(),
];
List<dynamic> pnrSlots(PnrResult p) => [
  p.pnr,
  p.trainNumber,
  p.trainName,
  p.journeyDate,
  p.source,
  p.destination,
  p.reservedTo,
  p.boarding,
  p.travelClass,
  p.quota,
  p.chart,
  p.fare,
  p.arrival,
  p.departure,
  p.distance,
  p.cancelled,
  [
    for (final x in p.passengers)
      [x.serial, x.booked, x.current, x.coach, x.berth, x.kind],
  ],
];
List<dynamic> instanceSlots(TrainInstance t) => [t.startDate, t.status];
int n = 0;
List<dynamic> replay(Input m) {
  final data = <String, String>{
    for (final key in ['cfg', 'cfg_secure'])
      if (m.containsKey(key)) key: jsonEncode(m[key]),
  };
  final copy = SettingsReplay(data);
  copy.load();
  if (m['save'] == true && copy.current != null) copy.save();
  return [
    copy.events,
    copy.current?.toMap(),
    copy.snapshot.map((k, v) => MapEntry(k, jsonDecode(v))),
  ];
}

void check(dynamic actual, dynamic expected) {
  if (jsonEncode(actual) != jsonEncode(expected))
    throw StateError('Case $n: $actual != $expected');
  n++;
}

Future<void> main() async {
  final cases =
      jsonDecode(File('test/fixtures/p3.json').readAsStringSync()) as List;
  for (final [id, v, expected] in cases.cast<List>()) {
    final actual = switch (id) {
      7808 => statusGroup(v),
      7821 => showsConfirmed(v),
      7811 => journeyLabel(v),
      7817 => timeLabel(v),
      18493 => replay(v),
      14917 => jsonDecode(AppSettings.decode(jsonEncode(v)).encode()),
      8772 => SavedPassenger.fromMap(v).toMap(),
      6822 => stationCode(v),
      7012 => displayGroup(v),
      8771 => savedProvider(v),
      8770 => AppSettings.fromMap(v).toMap(),
      7758 => runSlots(TrainRun.fromMap(v)),
      7759 => stopSlots(TrainStop.fromMap(v)),
      7760 => delayMinutes(v),
      7769 => runDate(DateTime(v[0], v[1], v[2])),
      7770 => instanceSlots(TrainInstance.fromMap(v)),
      7825 => pnrSlots(PnrResult.fromMap(v)),
      7826 => pickValue(v, ['a', 'b']),
      _ => throw StateError('Unknown region $id'),
    };
    check(actual, expected);
  }
  print('P3 ARM64 comparisons passed: $n');
  final baseline = n;
  final original = {'cfg': '{"tr":"demo"}'};
  final isolated = SettingsReplay(original);
  isolated.load();
  check(original, {'cfg': '{"tr":"demo"}'});
  check(isolated.current!.train, 'demo');
  check(isolated.snapshot.keys.toList(), ['cfg_secure']);
  isolated.current!.train = 'changed';
  isolated.save();
  check(original['cfg'], '{"tr":"demo"}');
  check(jsonDecode(isolated.snapshot['cfg_secure']!)['tr'], 'changed');
  final broken = SettingsReplay({'cfg_secure': '{', 'cfg': '{}'})..load();
  check(broken.current, null);
  check(broken.events.last, 'notify');
  final s = AppSettings.decode(
    '{"pax":[{"name":"Demo","age":21},{}],"bv":"other","um":"QR","sd":25.9}',
  );
  check(s.passengers.length, 2);
  check(s.passengers.first.name, 'Demo');
  check(s.passengers.last.age, 25);
  check(s.sd, 25);
  check(s.bv, 'IRCTC');
  check(s.um, 'QR');
  check(AppSettings.decode(s.encode()).toMap(), s.toMap());
  final p = SavedPassenger.fromMap({'name': 'Demo', 'age': 28});
  for (int i = 0; i < 7; i++) {
    s.appendPassenger(p);
  }
  check(s.passengers.length, 6);
  s.replacePassenger(0, p);
  check(s.passengers.first.age, 28);
  check(s.passengers[1].age, 25);
  check(
    passengerErrors(' A ', '0').name,
    'Enter the full name (at least 2 letters)',
  );
  check(passengerErrors(' AB ', '1').name, null);
  for (final x in ['', '0', '126', 'abc', '1.0', '-1']) {
    check(passengerErrors('AA', x).age, 'Enter age between 1 and 125');
  }
  for (final x in ['1', '125', ' 25 ']) {
    check(passengerErrors('AA', x).age, null);
  }
  for (final fn in [
    () => AppSettings.fromMap({'sd': '60'}),
    () => AppSettings.fromMap({'f': 1}),
    () => AppSettings.fromMap({
      'pax': [true],
    }),
    () => AppSettings.fromMap({'pax': false}),
    () => AppSettings.decode('[]'),
    () => AppSettings.decode('bad'),
    () => s.replacePassenger(6, p),
    () => TrainRun.fromMap({}),
  ]) {
    bool failed = false;
    try {
      fn();
    } on TypeError {
      failed = true;
    } on FormatException {
      failed = true;
    } on RangeError {
      failed = true;
    }
    check(failed, true);
  }
  final cache = TrainCache();
  final memory = Memory();
  Future<Memory> open() async => memory;
  await saveExtraTrain(cache, open, '', 'name');
  await saveExtraTrain(cache, open, '001', '');
  check(memory.calls, []);
  await saveExtraTrain(cache, open, '001', 'A');
  check(memory.data['extra_trains'], ['001|A']);
  check(cache.entries, null);
  await cache.loadTrains(
    (_) async => '002|catalog',
    (key) async => memory.data[key],
  );
  check(cache.entries!.map((e) => e.code).toList(), ['001', '002']);
  await saveExtraTrain(cache, open, '001', 'New');
  check(cache.entries!.map((e) => e.name).toList(), ['New', 'catalog']);
  check(memory.data['extra_trains'], ['001|New']);
  memory.data['extra_trains'] = List.generate(211, (i) => '$i|row');
  await saveExtraTrain(cache, open, '1', 'A|B');
  final entries = memory.data['extra_trains'] as List<String>;
  check(entries.length, 200);
  check(entries.first, '1|A|B');
  check(entries.where((x) => x.startsWith('1|')).length, 1);
  check(entries.contains('10|row'), true);
  check(entries.last, '199|row');
  check(
    PnrResult.fromMap({
      'passengerList': [false, {}, null, {}],
    }).passengers.map((p) => p.serial).toList(),
    [1, 2],
  );
  check(PnrResult.fromMap({'passengerList': 'x'}).passengers.isEmpty, true);
  check(
    TrainRun.fromMap({
      'STNS': [null, 'x', {}],
    }).stops.length,
    1,
  );
  print('P3 additional local checks passed: ${n - baseline}');
}
