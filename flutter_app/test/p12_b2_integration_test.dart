import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tatkalpro_recovery/history/local_history_tile.dart';
import 'package:tatkalpro_recovery/main.dart';
import 'package:tatkalpro_recovery/state/app_state.dart';

void main() {
  testWidgets(
      'P12-B2 Integration: Home -> My bookings -> Local bookings with mocked SharedPreferences, no writes, no PII, preserves existing controls',
      (tester) async {
    const row = <String, Object?>{
      'train': '00851',
      'from': 'NDLS',
      'to': 'HWH',
      'travel_date': '2026-12-30',
      'class': '3A',
      'status': 'SUCCESS',
      'pnr': '0000000000',
      'user': 'HIDDEN_USER',
      'passengers': <Map<String, Object?>>[
        <String, Object?>{'name': 'HIDDEN_PAX'},
      ],
    };
    final encoded = jsonEncode(<Object?>[row, row]);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'booking_history_v1': encoded,
      'unrelated_pref': 'untouched',
    });

    final state = AppStateController(store: InMemorySecureStore());
    await tester.pumpWidget(TatkalProRecoveryApp(state: state));

    await tester.tap(find.byKey(const Key('menu_My bookings')));
    await tester.pumpAndSettle();

    // Existing controls remain present and accessible.
    expect(find.byKey(const Key('openPnrLookupTile')), findsOneWidget);
    expect(find.byKey(const Key('openCancelPnrPreviewTile')), findsOneWidget);
    expect(find.text('Offline recovery mode'), findsOneWidget);
    expect(find.text('Local bookings (2)'), findsOneWidget);

    // Navigate into Saved bookings
    await tester.tap(find.text('Local bookings (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Saved bookings'), findsOneWidget);
    expect(find.text('NDLS → HWH'), findsNWidgets(2));
    expect(find.textContaining('00851'), findsNWidgets(2));
    expect(find.textContaining('SUCCESS'), findsNWidgets(2));

    // Sensitive fields MUST NOT be exposed.
    for (final secret in const <String>[
      '0000000000',
      'HIDDEN_USER',
      'HIDDEN_PAX',
    ]) {
      expect(find.textContaining(secret), findsNothing);
    }

    // Back to My bookings and verify PNR Status screen still navigates cleanly.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('openPnrLookupTile')));
    await tester.pumpAndSettle();
    expect(find.text('PNR Status'), findsOneWidget);

    // Verify SharedPreferences was NEVER written, cleared, or mutated.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), <String>{'booking_history_v1', 'unrelated_pref'});
    expect(prefs.getString('booking_history_v1'), encoded);
    expect(prefs.getString('unrelated_pref'), 'untouched');
  });

  testWidgets(
      'P12-B2 Integration: Home -> My bookings handles empty mocked SharedPreferences without creating keys',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = AppStateController(store: InMemorySecureStore());
    await tester.pumpWidget(TatkalProRecoveryApp(state: state));

    await tester.tap(find.byKey(const Key('menu_My bookings')));
    await tester.pumpAndSettle();
    expect(find.text('No local bookings'), findsOneWidget);
    expect(find.byKey(const Key('openPnrLookupTile')), findsOneWidget);
    expect(find.byKey(const Key('openCancelPnrPreviewTile')), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  testWidgets(
      'P12-B2 Integration: Malformed history does not block My bookings controls & Retry recovers after error',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LocalHistoryTile(
            reader: (_) async {
              calls++;
              if (calls == 1) throw StateError('disk error');
              if (calls == 2) return '{bad_json';
              return '[{"from":"A","to":"B","train":"00851","status":"FAILED"}]';
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unable to read saved history'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Saved history format not recognized'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Local bookings (1)'), findsOneWidget);
  });
}
