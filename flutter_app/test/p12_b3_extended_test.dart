import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tatkalpro_recovery/history/history_stats.dart';
import 'package:tatkalpro_recovery/history/local_history.dart';
import 'package:tatkalpro_recovery/history/local_history_tile.dart';

HistoryEntry _entry({
  String status = 'FAILED',
  String date = '',
  String travelDate = '',
  String from = 'NDLS',
  String to = 'BCT',
  String train = '12952',
}) =>
    HistoryEntry.fromMap(<String, dynamic>{
      'status': status,
      'date': date,
      'travel_date': travelDate,
      'from': from,
      'to': to,
      'train': train,
    });

void main() {
  test('P12-B3-Ext: Empty history & mixed statuses including TICKET_CANCELLED', () {
    final now = DateTime(2026, 12, 27);
    final empty = HistoryStats.fromRows(const <HistoryEntry>[], now);
    expect([empty.total, empty.successful, empty.failed, empty.thisMonth], [0, 0, 0, 0]);
    expect(empty.rawPercent, 0.0);
    expect(empty.displayPercent, 0);

    final mixed = <HistoryEntry>[
      _entry(status: 'SUCCESS', date: '2026-12-01'),
      _entry(status: 'TICKET_CANCELLED', date: '2026-12-15'),
      _entry(status: 'FAILED', date: '2026-12-20'),
      _entry(status: 'PAYMENT_PENDING', date: '2026-12-21'),
      _entry(status: 'OTHER', date: '2026-11-30'),
    ];
    final stats = HistoryStats.fromRows(mixed, now);
    expect(stats.total, 5);
    expect(stats.successful, 2); // SUCCESS + TICKET_CANCELLED
    expect(stats.failed, 3); // total - successful
    expect(stats.thisMonth, 4);
    expect(stats.rawPercent, 40.0);
    expect(stats.displayPercent, 40);
  });

  test('P12-B3-Ext: Provisional rounding tie boundaries (1/8, 3/8, 7/8)', () {
    // Note: displayPercent uses Dart double.round() provisionally pending exact
    // identification of Thread+0x7c8 leaf runtime symbol in stripped libflutter.so.
    final now = DateTime(2026, 12, 1);
    for (final spec in <(int, double, int)>[
      (1, 12.5, 13),
      (3, 37.5, 38),
      (7, 87.5, 88),
    ]) {
      final rows = List<HistoryEntry>.generate(
        8,
        (i) => _entry(status: i < spec.$1 ? 'SUCCESS' : 'FAILED'),
      );
      final stats = HistoryStats.fromRows(rows, now);
      expect(stats.total, 8);
      expect(stats.successful, spec.$1);
      expect(stats.rawPercent, spec.$2);
      expect(stats.displayPercent, spec.$3);
    }
  });

  test('P12-B3-Ext: Year boundaries, January zero-padding, invalid dates & duplicates', () {
    final jan = DateTime(2026, 1, 15);
    final rows = <HistoryEntry>[
      _entry(date: '2026-01-01', travelDate: '2025-12-31'), // match
      _entry(date: '2026-01-31', travelDate: '2025-01-01'), // match
      _entry(date: '2026-01-31', travelDate: '2025-01-01'), // duplicate match
      _entry(date: '2025-12-31', travelDate: '2026-01-15'), // wrong year
      _entry(date: '2027-01-01', travelDate: '2026-01-15'), // wrong year
      _entry(date: '2026-1-05'), // missing zero-pad
      _entry(date: ''), // empty
      _entry(date: 'not-a-date'), // invalid
      _entry(date: 'x2026-01-05'), // bad prefix
      _entry(date: '2026-01'), // exact prefix match per R8516
      _entry(date: '2026-01x'), // exact prefix match per R8516
    ];
    final stats = HistoryStats.fromRows(rows, jan);
    expect(stats.total, 11);
    expect(stats.thisMonth, 5);
  });

  testWidgets(
      'P12-B3-Ext: Large 500-record collection computes exact stats & scrolls lazily',
      (tester) async {
    final now = DateTime.now();
    final ym = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final rawRows = List<Map<String, Object?>>.generate(
      500,
      (i) => <String, Object?>{
        'from': 'ST$i',
        'to': 'DST$i',
        'train': i.toString().padLeft(5, '0'),
        'date': i < 100 ? '$ym-01' : '2020-01-01',
        'status': i % 4 == 0
            ? 'SUCCESS'
            : i % 4 == 1
                ? 'TICKET_CANCELLED'
                : 'FAILED',
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LocalHistoryTile(reader: (_) async => jsonEncode(rawRows)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Local bookings (500)'));
    await tester.pumpAndSettle();

    expect(find.text('Total 500'), findsOneWidget);
    expect(find.text('Successful 250'), findsOneWidget);
    expect(find.text('Failed 250'), findsOneWidget);
    expect(find.text('Success Rate 50%'), findsOneWidget);
    expect(find.text('This Month 100'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('ST499 → DST499'),
      800,
      maxScrolls: 120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('ST499 → DST499'), findsOneWidget);
  });

  testWidgets(
      'P12-B3-Ext: Narrow screen (320x640), 1.8x text scaling, no overflow, Retry intact, no SharedPreferences mutation',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final now = DateTime.now();
    final ym = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final encoded = jsonEncode(<Object?>[
      <String, Object?>{
        'from': 'NDLS',
        'to': 'HWH',
        'train': '00851',
        'date': '$ym-01',
        'status': 'SUCCESS',
      },
    ]);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'booking_history_v1': encoded,
      'keep_key': 'keep_val',
    });

    var attempt = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
          child: Scaffold(
            body: LocalHistoryTile(
              reader: (_) async {
                attempt++;
                if (attempt == 1) throw StateError('temp failure');
                return encoded;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unable to read saved history'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Local bookings (1)'));
    await tester.pumpAndSettle();

    for (final label in const <String>[
      'Total 1',
      'Successful 1',
      'Failed 0',
      'Success Rate 100%',
      'This Month 1',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(tester.takeException(), isNull);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), <String>{'booking_history_v1', 'keep_key'});
    expect(prefs.getString('booking_history_v1'), encoded);
    expect(prefs.getString('keep_key'), 'keep_val');
  });
}
