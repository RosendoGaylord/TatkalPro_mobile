import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatkalpro_recovery/history/history_detail.dart';
import 'package:tatkalpro_recovery/history/history_detail_page.dart';
import 'package:tatkalpro_recovery/history/local_history.dart'
    show HistoryEntry;
import 'package:tatkalpro_recovery/history/local_history_tile.dart';

Map<String, dynamic> sample(String status, String refund) => {
  'train': '00851',
  'from': 'A',
  'to': 'B',
  'date': '2001-01-01',
  'travel_date': '2030-01-02',
  'class': 'SL',
  'pnr': 'PRIVATE_PNR',
  'user': 'PRIVATE_ACCOUNT',
  'failure_reason': 'PRIVATE_REASON',
  'passengers': [
    {'name': 'PRIVATE_NAME'},
    {'name': 'PRIVATE_NAME'},
  ],
  'status': status,
  'refund': refund,
};

Future<void> showDetail(WidgetTester t, String status, String refund) async {
  await t.pumpWidget(
    MaterialApp(
      home: HistoryDetailPage(
        detail: HistoryDetail(HistoryEntry.fromMap(sample(status, refund))),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'B4 duplicate routes select exact index and back preserves stats',
    (t) async {
      int reads = 0;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LocalHistoryTile(
              reader: (key) async {
                expect(key, 'booking_history_v1');
                reads++;
                return jsonEncode([
                  sample('TICKET_CANCELLED', '12.00'),
                  sample('TICKET_CANCELLED', '0'),
                ]);
              },
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Local bookings (2)'));
      await t.pumpAndSettle();
      for (final i in [2, 1]) {
        final tile = find.byKey(ValueKey('history-detail-$i'));
        await t.ensureVisible(tile);
        await t.pumpAndSettle();
        await t.tap(tile);
        await t.pumpAndSettle();
        expect(find.text('Booking details'), findsOneWidget);
        expect(find.text(i == 2 ? '0' : '12.00'), findsOneWidget);
        await t.pageBack();
        await t.pumpAndSettle();
        expect(find.text('Total 2'), findsOneWidget);
        expect(find.text('A → B'), findsNWidgets(2));
      }
      expect(reads, 1);
    },
  );
  testWidgets('B4 trip fields and count without private identifiers', (
    t,
  ) async {
    await showDetail(t, 'SUCCESS', '456');
    for (final v in [
      '00851',
      'A → B',
      '2030-01-02',
      'SL',
      'Passenger(s)',
      '2',
      'SUCCESS',
    ]) {
      expect(find.text(v), findsOneWidget);
    }
    expect(find.textContaining('PRIVATE_'), findsNothing);
    expect(find.text('2001-01-01'), findsNothing);
    expect(find.text('Refund ₹'), findsNothing);
    expect(find.text('456'), findsNothing);
  });
  testWidgets('B4 suppress empty and non-cancelled refunds', (t) async {
    for (final pair in [
      ['TICKET_CANCELLED', ''],
      ['PAYMENT_PENDING', '123'],
      ['ticket_cancelled', '123'],
      ['FAILED', '123'],
    ]) {
      await showDetail(t, pair.first, pair.last);
      expect(find.text('Refund ₹'), findsNothing);
      expect(find.text('123'), findsNothing);
    }
  });
  testWidgets('B4 refund text stays verbatim', (t) async {
    for (final value in ['0', '  ', '000.90']) {
      await showDetail(t, 'TICKET_CANCELLED', value);
      expect(find.text('Refund ₹'), findsOneWidget);
      expect(find.text(value), findsOneWidget);
    }
  });
}
