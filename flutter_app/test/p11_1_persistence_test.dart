import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tatkalpro_recovery/platform/native_adapters.dart';
import 'package:tatkalpro_recovery/screens/passenger_form_screen.dart';
import 'package:tatkalpro_recovery/state/app_state.dart';

class _FaultingAsyncSecureStore implements AsyncSecureKeyValueStore {
  final Map<String, String> data = <String, String>{};
  bool failRead = false;
  bool failWrite = false;
  bool corruptReadBack = false;
  bool failDelete = false;
  int writeCount = 0;
  int deleteCount = 0;
  final List<String> events = <String>[];

  @override
  Future<String?> read(String key) async {
    events.add('read:$key');
    if (failRead) throw StateError('simulated read failure');
    if (corruptReadBack &&
        writeCount > 0 &&
        key == RecoveredStorageSchema.settingsKey) {
      return '{"corrupted":true}';
    }
    return data[key];
  }

  @override
  Future<void> write(String key, String value) async {
    events.add('write:$key');
    writeCount++;
    if (failWrite) throw StateError('simulated write failure');
    data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    events.add('delete:$key');
    deleteCount++;
    if (failDelete) throw StateError('simulated delete failure');
    data.remove(key);
  }
}

void main() {
  test('P11.1 Step 2-4: Adapted Helium probe — md/mo, pm, ui, unknown keys, and passenger extras preserved on targeted edits',
      () async {
    final sec = _FaultingAsyncSecureStore();
    final prefs = InMemoryPreferencesStore();
    final base = <String, Object?>{
      'md': 'manual',
      'mo': 'opaque_mo_sentinel',
      'ui': 'synthetic@upi',
      'pm': 'PAYTM', // non-retained provider: must NOT mutate on station edit
      'f': 'OLD',
      't': 'END',
      'tr': '00851', // leading zeros must survive
      'q': 'TATKAL',
      'pax': <Map<String, Object?>>[
        <String, Object?>{
          'name': 'Test',
          'age': 22,
          'gender': 'M',
          'berth': 'LB',
          'catering': 'Veg',
          'extra_pax_field': 'keep_pax',
        },
      ],
      'extra_top_field': 'keep_top',
      'nested_unknown': <String, Object?>{'a': 1},
    };
    sec.data[RecoveredStorageSchema.settingsKey] = jsonEncode(base);

    final state = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: sec,
      preferencesStore: prefs,
    );
    await state.initFromDevice();
    expect(state.bookingMode, 'manual');
    expect(state.trainNumber, '00851');

    // Targeted station edit: ONLY 'f' may change.
    state.setFromStation('NEW');
    await state.flush();
    final afterStation =
        jsonDecode(sec.data[RecoveredStorageSchema.settingsKey]!)
            as Map<String, Object?>;
    expect(afterStation['f'], 'NEW');
    for (final k in base.keys.where((k) => k != 'f')) {
      expect(
        jsonEncode(afterStation[k]),
        jsonEncode(base[k]),
        reason: 'Station edit unexpectedly changed key "$k"',
      );
    }

    // Mode edit: ONLY 'md' may change — 'mo' MUST remain untouched!
    state.setBookingMode('auto');
    await state.flush();
    final afterMode =
        jsonDecode(sec.data[RecoveredStorageSchema.settingsKey]!)
            as Map<String, Object?>;
    expect(afterMode['md'], 'auto');
    expect(afterMode['mo'], 'opaque_mo_sentinel');
    expect(afterMode['ui'], 'synthetic@upi');
    expect(afterMode['pm'], 'PAYTM');
    expect(afterMode['tr'], '00851');
    expect(afterMode['extra_top_field'], 'keep_top');

    // Targeted passenger edit: merge changed row while preserving extra_pax_field!
    state.updatePassenger(
      0,
      const RecoveredPassenger(
        fullName: 'Test Updated',
        age: 23,
        gender: 'M',
        berth: 'SL',
        catering: 'Jain Meal',
      ),
    );
    await state.flush();
    final afterPax =
        jsonDecode(sec.data[RecoveredStorageSchema.settingsKey]!)
            as Map<String, Object?>;
    final pax0 = (afterPax['pax'] as List).first as Map;
    expect(pax0['name'], 'Test Updated');
    expect(pax0['age'], 23);
    expect(pax0['berth'], 'SL');
    expect(pax0['catering'], 'Jain Meal');
    expect(pax0['extra_pax_field'], 'keep_pax');
  });

  test('P11.1 Step 5a: Valid legacy cfg migrates only after verified read-back; tp_license_v1 untouched',
      () async {
    final sec = _FaultingAsyncSecureStore();
    sec.data[RecoveredStorageSchema.licenseKey] = 'license-untouched';
    final legacy = jsonEncode(<String, Object?>{
      'f': 'cstm',
      't': 'ald',
      'md': 'auto',
      'mo': 'legacy_mo',
      'tr': '00851',
      'extra': 'from_legacy',
    });
    sec.data[RecoveredStorageSchema.legacySettingsKey] = legacy;

    final state = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: sec,
    );
    await state.initFromDevice();

    expect(sec.data[RecoveredStorageSchema.licenseKey], 'license-untouched');
    expect(sec.data.containsKey(RecoveredStorageSchema.legacySettingsKey), isFalse);
    expect(sec.data[RecoveredStorageSchema.settingsKey], legacy);
    expect(state.fromStation, 'CSMT');
    expect(state.toStation, 'PRYJ');
    expect(state.bookingMode, 'auto');
    expect(state.trainNumber, '00851');
    // Write -> read-back verify -> delete order
    expect(
      sec.events.indexOf('write:${RecoveredStorageSchema.settingsKey}'),
      lessThan(sec.events.indexOf('delete:${RecoveredStorageSchema.legacySettingsKey}')),
    );
  });

  test('P11.1 Step 5b: Invalid legacy JSON is NOT migrated and NOT deleted',
      () async {
    final sec = _FaultingAsyncSecureStore();
    sec.data[RecoveredStorageSchema.licenseKey] = 'license-untouched';
    sec.data[RecoveredStorageSchema.legacySettingsKey] = '{not valid json';

    final state = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: sec,
    );
    await state.initFromDevice();

    expect(sec.data.containsKey(RecoveredStorageSchema.settingsKey), isFalse);
    expect(sec.data[RecoveredStorageSchema.legacySettingsKey], '{not valid json');
    expect(sec.deleteCount, 0);
    expect(sec.data[RecoveredStorageSchema.licenseKey], 'license-untouched');
    expect(state.lastPersistenceError, isNotNull);
  });

  test('P11.1 Step 5c: Existing valid cfg_secure wins; legacy cfg deleted cleanly',
      () async {
    final sec = _FaultingAsyncSecureStore();
    final secureVal = jsonEncode(<String, Object?>{'f': 'NDLS', 'md': 'manual'});
    final legacyVal = jsonEncode(<String, Object?>{'f': 'BCT', 'md': 'auto'});
    sec.data[RecoveredStorageSchema.settingsKey] = secureVal;
    sec.data[RecoveredStorageSchema.legacySettingsKey] = legacyVal;

    final state = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: sec,
    );
    await state.initFromDevice();

    expect(sec.data[RecoveredStorageSchema.settingsKey], secureVal);
    expect(sec.data.containsKey(RecoveredStorageSchema.legacySettingsKey), isFalse);
    expect(state.fromStation, 'NDLS');
    expect(state.bookingMode, 'manual');
  });

  test('P11.1 Step 5d: Corrupt cfg_secure with valid legacy cfg NEVER deletes legacy cfg and blocks destructive writes',
      () async {
    final sec = _FaultingAsyncSecureStore();
    final legacyVal = jsonEncode(<String, Object?>{'f': 'HWH', 'md': 'auto', 'mo': 'keep'});
    sec.data[RecoveredStorageSchema.settingsKey] = '{corrupt_secure';
    sec.data[RecoveredStorageSchema.legacySettingsKey] = legacyVal;

    final state = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: sec,
    );
    await state.initFromDevice();

    // Neither copy is destroyed; writes are blocked until corruption is resolved.
    expect(sec.data[RecoveredStorageSchema.settingsKey], '{corrupt_secure');
    expect(sec.data[RecoveredStorageSchema.legacySettingsKey], legacyVal);
    expect(sec.deleteCount, 0);
    expect(state.lastPersistenceError, isNotNull);
    expect(state.writesBlocked, isTrue);

    state.setFromStation('MAS');
    await state.flush();
    expect(sec.writeCount, 0);
    expect(sec.data[RecoveredStorageSchema.settingsKey], '{corrupt_secure');
    expect(sec.data[RecoveredStorageSchema.legacySettingsKey], legacyVal);
  });

  test('P11.1 Step 5e: Simulated secure read failure blocks overwriting existing data',
      () async {
    final sec = _FaultingAsyncSecureStore();
    final original = jsonEncode(<String, Object?>{'f': 'NDLS', 'md': 'auto'});
    sec.data[RecoveredStorageSchema.settingsKey] = original;
    sec.failRead = true;

    final state = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: sec,
    );
    await state.initFromDevice();

    expect(state.writesBlocked, isTrue);
    expect(state.lastPersistenceError, isNotNull);
    state.setFromStation('BCT');
    await state.flush();
    expect(sec.writeCount, 0);
    expect(sec.data[RecoveredStorageSchema.settingsKey], original);
  });

  test('P11.1 Step 5f: Simulated secure write failure during migration preserves legacy cfg',
      () async {
    final sec = _FaultingAsyncSecureStore();
    final legacy = jsonEncode(<String, Object?>{'f': 'NDLS', 'md': 'manual'});
    sec.data[RecoveredStorageSchema.legacySettingsKey] = legacy;
    sec.failWrite = true;

    final state = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: sec,
    );
    await state.initFromDevice();

    expect(sec.deleteCount, 0);
    expect(sec.data[RecoveredStorageSchema.legacySettingsKey], legacy);
    expect(state.lastPersistenceError, isNotNull);
  });

  test('P11.1 Step 5g: Migration read-back verification mismatch preserves legacy cfg',
      () async {
    final sec = _FaultingAsyncSecureStore();
    final legacy = jsonEncode(<String, Object?>{'f': 'NDLS', 'md': 'manual'});
    sec.data[RecoveredStorageSchema.legacySettingsKey] = legacy;
    sec.corruptReadBack = true;

    final state = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: sec,
    );
    await state.initFromDevice();

    expect(sec.deleteCount, 0);
    expect(sec.data[RecoveredStorageSchema.legacySettingsKey], legacy);
    expect(state.lastPersistenceError, isNotNull);
  });

  test('P11.1 Step 5h: Repeated initFromDevice and rapid consecutive edits stay consistent across restart',
      () async {
    final sec = _FaultingAsyncSecureStore();
    final prefs = InMemoryPreferencesStore();
    sec.data[RecoveredStorageSchema.settingsKey] = jsonEncode(<String, Object?>{
      'mo': 'stay_opaque',
      'pm': 'CREDIT_CARD',
      'extra': 42,
    });

    final s1 = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: sec,
      preferencesStore: prefs,
    );
    await s1.initFromDevice();
    await s1.initFromDevice(); // idempotent repeat

    s1.setFromStation('NDLS');
    s1.setToStation('BCT');
    s1.setBookingMode('auto');
    s1.setJourneyDate('2026-12-31');
    s1.setTrainSelection('00851', travelCls: '2A', q: 'TATKAL', trainName: 'Zero Lead');
    s1.setScheduleDelay(-15);
    await s1.flush();

    // Fresh controller simulates full process restart
    final s2 = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: sec,
      preferencesStore: prefs,
    );
    await s2.initFromDevice();
    expect(s2.fromStation, 'NDLS');
    expect(s2.toStation, 'BCT');
    expect(s2.bookingMode, 'auto');
    expect(s2.journeyDate, '2026-12-31');
    expect(s2.trainNumber, '00851');
    expect(s2.travelClass, '2A');
    expect(s2.quota, 'TATKAL');
    expect(s2.scheduleDelay, -15);
    expect(s2.hasPaymentMethod, isTrue);
    expect(s2.extraTrains.first, '00851|Zero Lead');

    final persisted =
        jsonDecode(sec.data[RecoveredStorageSchema.settingsKey]!)
            as Map<String, Object?>;
    expect(persisted['mo'], 'stay_opaque');
    expect(persisted['pm'], 'CREDIT_CARD');
    expect(persisted['extra'], 42);
  });
}
