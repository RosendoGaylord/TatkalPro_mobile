import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatkalpro_recovery/history/history_stats.dart';
import 'package:tatkalpro_recovery/history/local_history.dart';
import 'package:tatkalpro_recovery/history/local_history_tile.dart';

void main() {
  final now = DateTime(2026, 1, 2);
  test('empty avoids division by zero', () {
    final x = HistoryStats.fromRows([], now);
    expect(
      [x.total, x.failed, x.successful, x.thisMonth, x.displayPercent],
      [0, 0, 0, 0, 0],
    );
  });
  test('date field wins over travel date and duplicates remain', () {
    final a = HistoryEntry.fromMap({
      'date': '2026-01-07',
      'travel_date': '2025-01-07',
      'status': 'TICKET_CANCELLED',
    });
    final b = HistoryEntry.fromMap({
      'date': '2025-01-07',
      'travel_date': '2026-01-07',
      'status': 'PAYMENT_PENDING',
    });
    final x = HistoryStats.fromRows([a, b, a], now);
    expect([x.total, x.successful, x.failed, x.thisMonth], [3, 2, 1, 2]);
  });
  test('status equality is exact', () {
    expect(HistoryStats.qualifies('SUCCESS '), isFalse);
    expect(HistoryStats.qualifies('success'), isFalse);
    expect(HistoryStats.qualifies('TICKET_CANCELLED'), isTrue);
  });
  testWidgets(
    'Summary leaves duplicate rows intact without exposing identifiers',
    (t) async {
      const record =
          '{"from":"A","to":"B","user":"PRIVATE","pnr":"0000000000","status":"SUCCESS"}';
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LocalHistoryTile(reader: (_) async => '[$record,$record]'),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Local bookings (2)'));
      await t.pumpAndSettle();
      for (final label in [
        'Total 2',
        'Successful 2',
        'Failed 0',
        'Success Rate 100%',
        'This Month 0',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('A → B'), findsNWidgets(2));
      expect(find.textContaining('PRIVATE'), findsNothing);
      expect(find.textContaining('0000000000'), findsNothing);
    },
  );
}
