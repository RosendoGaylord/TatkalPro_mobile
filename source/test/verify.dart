import 'dart:convert';
import 'dart:io';

import '../lib/recovered.dart';
import '../lib/constants.dart';

int count = 0;
void check(Object? a, Object? b) {
  if (jsonEncode(a) != jsonEncode(b)) throw StateError('Check $count failed');
  count++;
}

Future<void> main() async {
  final pool = jsonDecode(File('../dart/pool.json').readAsStringSync()) as Map;
  for (final (values, kind) in [
    (strings, 'string'),
    (arrays, 'array'),
    (maps, 'pairs'),
  ]) {
    for (final entry in values.entries) {
      check(entry.value, pool[entry.key.toString()][kind]);
    }
  }
  print('Pool values compared: $count');
  final initial = count;
  for (final (lookup, id, fallback) in [
    (providerLabel, 14926, ''),
    (quotaText, 11005, '?'),
    (mealChoice, 14923, 'Veg'),
    (berthChoice, 14924, 'Lower'),
    (berthLongName, 14799, 'Lower Berth'),
    (berthLabel, 12913, '?'),
    (genderLabel, 12915, '?'),
    (quotaLabel, 11317, '?'),
  ]) {
    for (final pair in maps[id]!) {
      check(lookup(pair[0] as String), pair[1]);
    }
    check(lookup('?'), fallback);
  }
  check(genderChoice('M'), 'Male');
  check(genderChoice('F'), 'Female');
  check(genderChoice('?'), 'Transgender');
  check(methodGroup('CREDIT_CARD'), 'CC');
  check(methodGroup('EWALLET_CC'), 'CC');
  check(methodGroup('DEBIT_CARD'), 'DC');
  check(methodGroup('EWALLET_DC'), 'DC');
  check(methodGroup('?'), 'UPI');
  check(checkPrintedName(' '), strings[11771]);
  check(checkPrintedName(' A '), strings[11772]);
  check(checkPrintedName(' A B. '), null);
  check(checkPrintedName('A1'), strings[11774]);
  check(digits('a 0-2!'), '02');
  for (final e in {
    '34': 'Amex',
    '37': 'Amex',
    '4': 'VISA',
    '51': 'Mastercard',
    '601': 'RuPay',
    '36': 'Diners',
    '56': 'Maestro',
    '': '',
    '0': '',
  }.entries) {
    check(brand(e.key), e.value);
  }
  check(isAmex('34'), true);
  check(isAmex('4'), false);
  check(requiredLength('34'), 4);
  check(requiredLength('4'), 3);
  check(checkLength('', ''), strings[11775]);
  check(checkLength('000', '4'), null);
  check(checkLength('0-00', '4'), 'CVV must be 3 digits');
  check(checkLength('000', '37'), 'CVV must be 4 digits');
  check(checkLength(' 0000 ', '37'), null);
  final sample = await loadRows(
    (_) async => '  X | One | two \r\n no separator\n | missing\nX|\n',
    'fixture',
  );
  check(sample.map((e) => [e.code, e.name]).toList(), [
    ['X', 'One | two'],
    ['X', ''],
  ]);
  int reads = 0;
  Future<String> load(String path) {
    reads++;
    return File(path).readAsString();
  }

  final c = StationCache();
  await c.loadStations(load);
  await c.loadStations(load);
  check(reads, 1);
  check(c.entries!.length, 8989);
  check(c.entries!.first.code, 'AABH');
  check(c.entries!.last.name, 'Zawar');
  final trains = await loadRows(load, strings[11681]!);
  check(trains.length, 6176);
  check(trains.first.code, '00851');
  check(trains.last.name, 'NAMO BHARAT RAPID RAIL');
  final pref = BrowserPreference();
  final writes = <String>[];
  for (final x in [true, false]) {
    await pref.save(
      x,
      () async => (k, v) async {
        writes.add('$k=$v');
        return true;
      },
    );
    check(pref.gecko, x);
  }
  check(writes, ['browser_engine=gecko', 'browser_engine=webview']);
  await pref.save(true, () async => throw Exception('fixture'));
  check(pref.gecko, true);
  check(normalizeExpiry(' 1/2030 '), '01/30');
  check(normalizeExpiry('1230'), '12/30');
  check(normalizeExpiry('130'), '01/30');
  check(normalizeExpiry('122030'), '12/30');
  check(normalizeExpiry('12'), '');
  final now = DateTime(2026, 12, 27);
  for (final e in {
    '': 11791,
    'no': 11792,
    '13/29': 11793,
    '11/26': 11794,
    '01/47': 11795,
  }.entries) {
    check(checkExpiry(e.key, now), strings[e.value]);
  }
  check(checkExpiry('12/26', now), null);
  check(checkExpiry('12/46', now), null);
  check(checkDigitSum(''), false);
  check(checkDigitSum('18'), true);
  check(checkDigitSum('19'), false);
  check(acceptedLengths('34'), [15]);
  check(acceptedLengths('36'), [14]);
  check(acceptedLengths('56'), [16, 19]);
  check(acceptedLengths('4'), [16]);
  check(checkNumber(''), strings[11798]);
  check(checkNumber('34'), 'Amex number must be 15 digits (you entered 2)');
  check(checkNumber('0' * 15 + '1'), strings[11802]);
  check(checkNumber('0' * 16), null);
  const test = (
    name: 'Example',
    age: 30,
    gender: 'F',
    berth: 'LB',
    meal: 'Non-Veg',
  );
  check(
    passengerText(test),
    '{name:"Example",age:"30",gender:"Female",berth:"Lower",catering:"Non Veg",cateringRaw:"Non-Veg"}',
  );
  check(
    passengerLongText(test),
    '{name:"Example",age:"30",gender:"Female",berth:"Lower Berth",catering:"Non-Veg"}',
  );
  final cache = TrainCache();
  await cache.loadTrains(load, (key) async {
    check(key, 'extra_trains');
    return ['00851|duplicate', 'invalid', 'testA|First', 'testB|Second'];
  });
  check(cache.entries!.length, 6178);
  check(cache.entries!.first.code, 'testB');
  await cache.loadTrains(
    load,
    (_) async => throw StateError('Unexpected second read'),
  );
  check(reads, 3);
  print('Offline checks: ${count - initial} passed. Total: $count.');
}
