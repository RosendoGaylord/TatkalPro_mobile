import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tatkalpro_recovery/platform/native_adapters.dart';
import 'package:tatkalpro_recovery/screens/passenger_form_screen.dart';
import 'package:tatkalpro_recovery/state/app_state.dart';

class _ControlledAsyncStore implements AsyncSecureKeyValueStore {
  final Map<String, String> data = <String, String>{};
  bool failRead = false;
  bool failWrite = false;
  bool mismatchReadBack = false;
  int writes = 0;
  int deletes = 0;

  @override
  Future<String?> read(String key) async {
    if (failRead) throw StateError('read boom');
    if (mismatchReadBack &&
        writes > 0 &&
        key == RecoveredStorageSchema.settingsKey) {
      return '{"f":"WRONG"}';
    }
    return data[key];
  }

  @override
  Future<void> write(String key, String value) async {
    writes++;
    if (failWrite) throw StateError('write boom');
    data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    deletes++;
    data.remove(key);
  }
}

Map<String, Object?> _pax(String name, int age, String tag) => <String, Object?>{
      'name': name,
      'age': age,
      'gender': 'M',
      'berth': 'LB',
      'catering': 'Veg',
      'tag': tag,
    };

void main() {
  test('P12-Ext: Hidden middle + multiple hidden rows + duplicate names with different metadata',
      () async {
    final disk = InMemoryAsyncSecureStore();
    final hiddenEmpty = _pax('', 25, 'h_empty');
    final hiddenMid = _pax('MidBad', 130, 'h_mid');
    const hiddenRaw = 'not-a-map';
    disk.data['cfg_secure'] = jsonEncode(<String, Object?>{
      'pax': <Object?>[
        hiddenEmpty,
        _pax('Same', 22, 'dup_1'),
        hiddenMid,
        hiddenRaw,
        _pax('Same', 22, 'dup_2'),
      ],
    });

    final c = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: disk,
    );
    await c.initFromDevice();
    expect(c.passengers.length, 2);

    // Edit second visible duplicate ('Same', tag dup_2) -> MUST leave dup_1 and all hidden rows intact!
    c.updatePassenger(
      1,
      const RecoveredPassenger(
        fullName: 'Second Edited',
        age: 35,
        gender: 'F',
        berth: 'SL',
        catering: 'Jain Meal',
      ),
    );
    await c.flush();

    // Restart and verify
    final reloaded = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: disk,
    );
    await reloaded.initFromDevice();
    expect(reloaded.passengers.length, 2);
    expect(reloaded.passengers[0].fullName, 'Same');
    expect(reloaded.passengers[1].fullName, 'Second Edited');

    final rawRows =
        (jsonDecode(disk.data['cfg_secure']!) as Map)['pax'] as List<Object?>;
    expect(rawRows.length, 5);
    expect(jsonEncode(rawRows[0]), jsonEncode(hiddenEmpty));
    expect((rawRows[1] as Map)['tag'], 'dup_1');
    expect(jsonEncode(rawRows[2]), jsonEncode(hiddenMid));
    expect(rawRows[3], hiddenRaw);
    expect((rawRows[4] as Map)['tag'], 'dup_2');
    expect((rawRows[4] as Map)['name'], 'Second Edited');
  });

  test('P12-Ext: Consecutive removals with hidden rows preserve hidden records without drift',
      () async {
    final disk = InMemoryAsyncSecureStore();
    final h1 = _pax('', 20, 'h1');
    final h2 = _pax('BadAge', 0, 'h2');
    disk.data['cfg_secure'] = jsonEncode(<String, Object?>{
      'pax': <Object?>[
        h1,
        _pax('One', 21, 'v1'),
        h2,
        _pax('Two', 22, 'v2'),
        _pax('Three', 23, 'v3'),
      ],
    });
    final c = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: disk,
    );
    await c.initFromDevice();
    expect(c.passengers.length, 3);

    c.removePassenger(0); // removes 'One' (slot 1)
    c.removePassenger(1); // removes 'Three' (now visible index 1)
    await c.flush();

    final rawRows =
        (jsonDecode(disk.data['cfg_secure']!) as Map)['pax'] as List<Object?>;
    expect(rawRows.length, 3);
    expect(jsonEncode(rawRows[0]), jsonEncode(h1));
    expect(jsonEncode(rawRows[1]), jsonEncode(h2));
    expect((rawRows[2] as Map)['tag'], 'v2');
    expect(c.passengers.single.fullName, 'Two');
  });

  test('P12-Ext: Six-passenger limit preserves overflow record without index drift on remove',
      () async {
    final disk = InMemoryAsyncSecureStore();
    final hidden = _pax('', 10, 'h0');
    final rows = <Object?>[
      hidden,
      for (var i = 1; i <= 7; i++) _pax('Pax $i', 20 + i, 'v$i'),
    ];
    disk.data['cfg_secure'] = jsonEncode(<String, Object?>{'pax': rows});

    final c = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: disk,
    );
    await c.initFromDevice();
    expect(c.passengers.length, 6);
    expect(
      c.addPassenger(
        const RecoveredPassenger(
          fullName: 'Blocked',
          age: 30,
          gender: 'M',
          berth: 'LB',
          catering: 'Veg',
        ),
      ),
      isFalse,
    );

    // Edit visible 5 ('Pax 6') -> overflow 'Pax 7' MUST stay untouched
    c.updatePassenger(
      5,
      const RecoveredPassenger(
        fullName: 'Pax 6 Edited',
        age: 26,
        gender: 'M',
        berth: 'UB',
        catering: 'Veg',
      ),
    );
    // Remove visible 0 ('Pax 1') -> overflow 'Pax 7' promotes cleanly into visible slot 5
    c.removePassenger(0);
    // Save must succeed with ZERO mapping conflict / drift!
    c.save();
    await c.flush();
    expect(c.writesBlocked, isFalse);
    expect(c.passengers.length, 6);
    expect(c.passengers.last.fullName, 'Pax 7');

    final after =
        (jsonDecode(disk.data['cfg_secure']!) as Map)['pax'] as List<Object?>;
    expect(after.length, 7);
    expect(jsonEncode(after[0]), jsonEncode(hidden));
    expect((after[5] as Map)['tag'], 'v6');
    expect((after[5] as Map)['name'], 'Pax 6 Edited');
    expect((after[6] as Map)['tag'], 'v7');
  });

  test('P12-Ext: Wrong JSON field types (um, pax, row.name, row.berth) lock writes & keep both copies',
      () async {
    for (final bad in <String>[
      '{"um":123}',
      '{"pax":"not-a-list"}',
      '{"pax":[{"name":99,"age":20}]}',
      '{"pax":[{"name":"A","age":20,"berth":7}]}',
    ]) {
      final disk = InMemoryAsyncSecureStore();
      disk.data['cfg_secure'] = bad;
      disk.data['cfg'] = '{"f":"NDLS"}';
      disk.data['tp_license_v1'] = 'lic-keep';
      final snapshot = Map<String, String>.from(disk.data);
      final c = AppStateController(
        store: InMemorySecureStore(),
        asyncSecureStore: disk,
      );
      await c.initFromDevice();
      expect(c.writesBlocked, isTrue, reason: 'Failed to lock on $bad');
      c.setFromStation('HWH');
      await c.flush();
      expect(disk.data, snapshot, reason: 'Disk mutated on $bad');
    }
  });

  test('P12-Ext: Mapping drift validates BEFORE mutating UI passenger list', () async {
    final disk = InMemoryAsyncSecureStore();
    disk.data['cfg_secure'] = jsonEncode(<String, Object?>{
      'pax': <Object?>[_pax('Alpha', 25, 'a')],
    });
    final syncStore = InMemorySecureStore();
    final c = AppStateController(store: syncStore, asyncSecureStore: disk);
    await c.initFromDevice();
    expect(c.passengers.single.fullName, 'Alpha');

    // Simulate external drift in the working copy before edit/remove
    syncStore.write('cfg_secure', jsonEncode(<String, Object?>{'pax': <Object?>[]}));
    c.updatePassenger(
      0,
      const RecoveredPassenger(
        fullName: 'Should Not Apply',
        age: 30,
        gender: 'M',
        berth: 'LB',
        catering: 'Veg',
      ),
    );
    expect(c.writesBlocked, isTrue);
    expect(c.passengers.single.fullName, 'Alpha');
  });

  test('P12-Ext: Migration & read/write failures never delete legacy cfg or license',
      () async {
    // 1. Write throw during migration
    final wFail = _ControlledAsyncStore()
      ..failWrite = true
      ..data['cfg'] = '{"f":"NDLS"}'
      ..data['tp_license_v1'] = 'lic';
    final c1 = AppStateController(store: InMemorySecureStore(), asyncSecureStore: wFail);
    await c1.initFromDevice();
    expect(c1.writesBlocked, isTrue);
    expect(wFail.deletes, 0);
    expect(wFail.data['cfg'], '{"f":"NDLS"}');
    expect(wFail.data['tp_license_v1'], 'lic');

    // 2. Read-back mismatch during migration
    final mFail = _ControlledAsyncStore()
      ..mismatchReadBack = true
      ..data['cfg'] = '{"f":"NDLS"}'
      ..data['tp_license_v1'] = 'lic';
    final c2 = AppStateController(store: InMemorySecureStore(), asyncSecureStore: mFail);
    await c2.initFromDevice();
    expect(c2.writesBlocked, isTrue);
    expect(mFail.deletes, 0);
    expect(mFail.data['cfg'], '{"f":"NDLS"}');

    // 3. Read failure locks writes
    final rFail = _ControlledAsyncStore()
      ..failRead = true
      ..data['cfg_secure'] = '{"f":"NDLS"}';
    final c3 = AppStateController(store: InMemorySecureStore(), asyncSecureStore: rFail);
    await c3.initFromDevice();
    expect(c3.writesBlocked, isTrue);
    c3.setFromStation('BCT');
    await c3.flush();
    expect(rFail.writes, 0);
  });
}
