import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tatkalpro_recovery/state/app_state.dart';
import 'package:tatkalpro_recovery/screens/passenger_form_screen.dart';

const key = 'cfg_secure';
const legacy = 'cfg';
void check(bool ok, String message) {
  if (!ok) throw StateError(message);
}

AppStateController controller(InMemoryAsyncSecureStore disk) =>
    AppStateController(store: InMemorySecureStore(), asyncSecureStore: disk);
Map<String, Object> row(int i) => {
  'name': 'Test',
  'age': 22,
  'gender': 'M',
  'berth': 'LB',
  'catering': 'Veg',
  'tag': i,
};
const edited = RecoveredPassenger(
  fullName: 'Edited',
  age: 23,
  gender: 'M',
  berth: 'LB',
  catering: 'Veg',
);
Future<void> exercise(String action) async {
  final disk = InMemoryAsyncSecureStore();
  final hidden = {...row(1), 'age': 0};
  final before = jsonEncode({
    'pax': [hidden, row(2)],
  });
  disk.data[key] = before;
  final c = controller(disk);
  await c.initFromDevice();
  if (c.writesBlocked) {
    check(disk.data[key] == before, 'blocked but modified');
    return;
  }
  check(
    c.passengers.length == 1,
    'Expected one visible row or explicit recovery lock',
  );
  if (action == 'edit') {
    c.updatePassenger(0, edited);
  } else if (action == 'remove') {
    c.removePassenger(0);
  } else {
    c.save();
  }
  await c.flush();
  final rows = jsonDecode(disk.data[key]!)['pax'] as List;
  check(
    rows.isNotEmpty && jsonEncode(rows.first) == jsonEncode(hidden),
    'Hidden first row lost or overwritten',
  );
  if (action == 'remove') {
    check(rows.length == 1, 'Selected row survived removal');
  } else {
    check(
      rows.length == 2 &&
          rows[1]['tag'] == 2 &&
          rows[1]['name'] == (action == 'edit' ? 'Edited' : 'Test'),
      'Wrong row or metadata',
    );
  }
}

void main() {
  for (final action in ['edit', 'remove', 'save']) {
    test('P12 hidden first passenger then $action', () => exercise(action));
  }
  for (final source in [key, legacy]) {
    test('P12 valid JSON, wrong field type in $source', () async {
      final disk = InMemoryAsyncSecureStore();
      disk.data[legacy] = source == legacy ? '{"sd":"bad"}' : '{"f":"NDLS"}';
      if (source == key) disk.data[key] = '{"sd":"bad"}';
      final copy = Map.of(disk.data);
      final c = controller(disk);
      try {
        await c.initFromDevice();
      } catch (_) {
        throw StateError(
          'Init threw. Legacy still present = ${disk.data.containsKey(legacy)}',
        );
      }
      check(
        c.writesBlocked,
        'Unreadable typed configuration should block writes',
      );
      c.setFromStation('HWH');
      await c.flush();
      check(
        copy.length == disk.data.length &&
            copy.entries.every((e) => disk.data[e.key] == e.value),
        'Disk changed before validation',
      );
    });
  }
  test(
    'P12 control valid migration, independent md/mo, station restart',
    () async {
      final disk = InMemoryAsyncSecureStore();
      disk.data[legacy] = '{"mo":"keep","md":"manual","tr":"00851"}';
      final c = controller(disk);
      await c.initFromDevice();
      c.setBookingMode('auto');
      c.setFromStation('NDLS');
      await c.flush();
      final next = controller(disk);
      await next.initFromDevice();
      check(
        !next.writesBlocked &&
            next.fromStation == 'NDLS' &&
            next.bookingMode == 'auto' &&
            next.trainNumber == '00851' &&
            jsonDecode(disk.data[key]!)['mo'] == 'keep',
        'Valid migration regression',
      );
    },
  );
}
