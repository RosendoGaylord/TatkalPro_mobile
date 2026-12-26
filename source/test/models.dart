import 'dart:io';
import 'dart:convert';

import '../lib/local_models.dart';
import '../lib/recovered.dart';

int count = 0;
void check(dynamic actual, dynamic expected) {
  if (jsonEncode(actual) != jsonEncode(expected))
    throw StateError('Case $count: $actual != $expected');
  count++;
}

class Memory implements LocalValues {
  final Row data = {};
  final List<String> calls = [];
  @override
  Object? read(String key) => data[key];
  @override
  Future<bool> write(String key, Object value) async {
    calls.add('write $key');
    data[key] = value;
    return true;
  }

  @override
  Future<bool> remove(String key) async {
    calls.add('remove $key');
    data.remove(key);
    return true;
  }
}

List<int> dateParts(DateTime v) => [v.year, v.month, v.day, v.hour];
Passenger asPassenger(Row m) => (
  name: m["name"],
  age: m["age"],
  gender: m["gender"],
  berth: m["berth"],
  meal: m["catering"],
);
Future<void> main() async {
  final cases =
      jsonDecode(File('test/fixtures/arm64.json').readAsStringSync()) as List;
  for (final [id, m, result] in cases.cast<List>()) {
    final value = switch (id) {
      6807 => methodGroup(m),
      6817 => providerLabel(m),
      6818 => quotaText(m),
      6824 => mealChoice(m),
      6825 => berthChoice(m),
      6826 => genderChoice(m),
      6849 => berthLongName(m),
      7069 => berthLabel(m),
      7072 => genderLabel(m),
      7095 => quotaLabel(m),
      6823 => passengerText(asPassenger(m)),
      6848 => passengerLongText(asPassenger(m)),
      6307 => shortTime(DateTime(m[0], m[1], m[2], m[3], m[4])),
      6308 => shortDate(DateTime(m[0], m[1], m[2], m[3], m[4])),
      6310 => quotaCategory(m),
      6312 => dateParts(calendarOpening(DateTime(2024, 3, 1), m[0], m[1])),
      6248 => makeHistory(
        now: DateTime(2026, 2, 3, 4, 5, 6),
        status: 'state',
        pnr: m,
        failureReason: 'reason',
        train: 'train',
        from: 'from',
        to: 'to',
        travelDate: 'travel',
        travelClass: 'class',
        quota: 'quota',
        passengers: [],
        user: 'user',
        site: 'site',
      ).toMap(),
      6255 => SavedPassenger.fromMap(m).summary(),
      6256 => SavedPassenger.fromMap(m).toMap(),
      6242 => HistoryEntry.fromMap(m).toMap(),
      6290 => SeatBoard.fromMap(m).toMap(),
      6292 => BoardTrain.fromMap(m).toMap(),
      6294 => SeatStatus.fromMap(m).toMap(),
      6313 => durationLabel(Duration(microseconds: m)),
      8779 => SeatBoard.fromMap({
        'f': m[0],
        't': m[1],
        'd': m[2],
        'q': m[3],
      }).key,
      _ => throw StateError('Unexpected region $id'),
    };
    check(value, result);
  }
  print('ARM64 comparisons passed: $count');
  final base = count;
  final calendar = jsonDecode(
    File('test/fixtures/calendar.json').readAsStringSync(),
  );
  check(acClasses.toList(), calendar['ac']);
  check(weekdays, calendar['weekdays']);
  check(months, calendar['months']);
  check(calendar['days'], [1, 60]);
  final day = DateTime(2024, 3, 1, 18);
  check(openingForQuota('other', 'CC', day), null);
  check(dateParts(openingForQuota('premium_tatkal', 'CC', day)!), [
    2024,
    2,
    29,
    10,
  ]);
  check(dateParts(openingForQuota('tatkal', 'SL', day)!), [2024, 2, 29, 11]);
  check(dateParts(openingForQuota('lower_berth', 'SL', day)!), [2024, 1, 1, 8]);
  final record = makeHistory(
    now: day,
    status: 'test',
    pnr: '',
    train: '',
    from: '',
    to: '',
    travelDate: '',
    travelClass: '',
    quota: '',
    passengers: [
      SavedPassenger.fromMap({'name': 'A', 'age': 20}),
    ],
    user: '',
    site: '',
  );
  check(record.passengers, [
    {'name': 'A', 'age': 20},
  ]);
  final mem = Memory();
  Future<Memory> open() async => mem;
  final store = SavedData(open);
  DateTime clock() => DateTime(2026, 2, 3, 4, 5, 6);
  DateTime unexpected() => throw StateError('Unnecessary clock read');
  await store.recordSuccess('p', 'site', clock);
  await store.recordSuccess('p', 'other', unexpected);
  check((await store.history()).length, 1);
  final first = (await store.history()).single;
  check(first.site, 'site');
  check(first.status, 'SUCCESS');
  check(first.timestamp, '2026-02-03 04:05:06');
  await store.appendHistory(
    HistoryEntry.fromMap({
      'pnr': 'p',
      'timestamp': 'other',
      'failure_reason': 'message',
      'passengers': [
        {'name': 'A', 'age': 7},
      ],
    }),
  );
  await store.appendHistory(
    HistoryEntry.fromMap({'pnr': 'different', 'timestamp': first.timestamp}),
  );
  await store.recordCancellation('p', 'sample', 'new', unexpected);
  final after = await store.history();
  check(after.length, 3);
  check(after.first.site, 'site');
  check(after.first.status, 'TICKET_CANCELLED');
  check(after[1].refund, 'sample');
  check(after[1].failureReason, 'message');
  check(after[1].passengers.single['age'], 7);
  check(after.last.status, 'FAILED');
  await store.removeTimestamp(first.timestamp);
  check((await store.history()).single.timestamp, 'other');
  await store.recordCancellation('q', 'r', 'S', clock);
  final last = (await store.history()).last;
  check(last.status, 'TICKET_CANCELLED');
  check(last.refund, 'r');
  check(last.site, 'S');
  check(last.pnr, 'q');
  await store.clearHistory();
  check((await store.history()).length, 0);
  final entry = HistoryEntry.fromMap({
    'passengers': [
      {'name': 'Example', 'extra': 7},
    ],
    'status': 'OK',
    'pnr': 'demo',
  });
  await store.saveHistory([entry]);
  check((await store.history()).single.toMap(), entry.toMap());
  check((await store.history()).single.passengers.single['extra'], 7);
  for (final v in [
    '',
    '{',
    'null',
    '[{},false]',
    '[{"pnr":0}]',
    '[{"passengers":[3]}]',
    '{}',
  ]) {
    mem.data['booking_history_v1'] = v;
    check((await store.history()).length, 0);
    check(mem.data['booking_history_v1'], v);
  }
  await store.clearHistory();
  check(mem.data.containsKey('booking_history_v1'), false);
  for (final key in ['rail_recent_pnrs', 'rail_recent_trains']) {
    check(await store.recents(key), []);
    for (final x in 'abcdefghba'.split('')) {
      await store.remember(key, x);
    }
    check(await store.recents(key), ['a', 'b', 'h', 'g', 'f', 'e']);
    mem.data[key] = ['x', 'a', 'b', 'a', 'x'];
    await store.remember(key, 'x');
    check(await store.recents(key), ['x', 'a', 'b', 'a']);
  }
  final browser = BrowserPreference();
  for (final mode in [null, 'webview', 'gecko', 'WebView', '']) {
    mem.data['browser_engine'] = mode;
    await store.loadBrowser(browser);
    check(browser.gecko, mode != 'webview');
  }
  final offline = SavedData(() async => throw Exception('offline'));
  browser.gecko = false;
  await offline.loadBrowser(browser);
  check(browser.gecko, false);
  check(await offline.recents('rail_recent_trains'), []);
  await offline.remember('rail_recent_trains', 'example');
  check(await store.balance() == ('', ''), true);
  await store.saveBalance('example', () => DateTime(2026, 2, 7, 6, 4));
  check(await store.balance() == ('example', '07/02 06:04'), true);
  final nested = {
    'f': 'F',
    't': 'T',
    'd': 'DATE',
    'q': 'Q',
    'u': -1234,
    'tr': [
      {
        'no': '007',
        'n': 'train',
        'dp': 'A',
        'ar': 'B',
        'du': 'C',
        'dy': 'D',
        'c': ['SL'],
        'x': {
          'SL': {
            'st': '01',
            'f': '02',
            's': '03',
            'd': [
              {'date': 'x', 'other': 3},
            ],
          },
        },
      },
    ],
  };
  final sample = SeatBoard.fromMap(nested);
  check(sample.toMap(), nested);
  check(sample.key, 'F|T|DATE|Q');
  mem.data['seat_fix'] = 1;
  mem.data['seat_board_v1'] = jsonEncode(nested);
  final cache = BoardCache(open);
  await cache.load();
  check(cache.current, sample.key);
  check(cache.seatClass, 'ALL');
  await cache.setSeatClass('SL');
  await cache.save();
  check(mem.data.containsKey('seat_board_v1'), false);
  final restored = BoardCache(open);
  await restored.load();
  check(restored.seatClass, 'SL');
  check(restored.boards[restored.current]?.toMap(), nested);
  for (int i = 1; i <= 9; i++) {
    restored.select(SeatBoard.fromMap({'f': '$i', 'u': i}));
  }
  await restored.save();
  check(restored.boards.length, 8);
  check(restored.boards.keys.first, '2|||TATKAL');
  check(restored.current, '9|||TATKAL');
  restored.select(null);
  check(restored.boards.length, 7);
  await restored.save();
  final stale = BoardCache(open);
  await stale.load();
  check(stale.current, null);
  check(stale.boards.length, 7);
  mem.data.remove('seat_fix');
  mem.calls.clear();
  final once = BoardCache(open);
  await once.load();
  check(mem.calls, [
    'remove seat_boards_v2',
    'remove seat_board_v1',
    'write seat_fix',
  ]);
  check(once.boards.isEmpty, true);
  check(mem.data['seat_fix'], 1);
  await once.load();
  check(mem.calls.length, 3);
  for (final fn in [
    () => SavedPassenger.fromMap({'age': '25'}),
    () => HistoryEntry.fromMap({'timestamp': 4}),
    () => SeatBoard.fromMap({'u': '42'}),
    () => SeatBoard.fromMap({
      'tr': [3],
    }),
    () => BoardTrain.fromMap({
      'c': [false],
    }),
    () => BoardTrain.fromMap({
      'x': {'SL': false},
    }),
    () => SeatStatus.fromMap({
      'd': [1],
    }),
    () => SeatStatus.fromMap({'st': 1}),
  ]) {
    bool failed = false;
    try {
      fn();
    } on TypeError {
      failed = true;
    }
    check(failed, true);
  }
  print('Additional local checks passed: ${count - base}');
}
