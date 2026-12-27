import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tatkalpro_recovery/history/history_detail.dart';
import 'package:tatkalpro_recovery/history/history_detail_page.dart';
import 'package:tatkalpro_recovery/history/local_history.dart'
    show HistoryEntry;
import 'package:tatkalpro_recovery/history/local_history_tile.dart';

void main() {
  testWidgets(
    'P12-B4-Ext: Narrow screen (320x640), 1.8x scaling, long wrapped text, zero passengers',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1.0;
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
      });

      final entry = HistoryEntry.fromMap(<String, dynamic>{
        'train': '00851-SPECIAL-EXPRESS-VERY-LONG-IDENTIFIER',
        'from': 'CHHATRAPATI_SHIVAJI_MAHARAJ_TERMINUS_MUMBAI',
        'to': 'THIRUVANANTHAPURAM_CENTRAL_LONG_STATION_NAME',
        'travel_date': '2026-12-31',
        'class': '3A',
        'status': 'TICKET_CANCELLED',
        'refund': '₹1234567890.50 (original verbatim string preserved)',
        'pnr': 'HIDDEN_PNR_999',
        'user': 'HIDDEN_USER_ACCOUNT',
        'failure_reason': 'HIDDEN_FAILURE_REASON',
        'passengers': <Map<String, dynamic>>[],
      });
      final before = jsonEncode(entry.toMap());
      final detail = HistoryDetail(entry);
      expect(jsonEncode(entry.toMap()), before);

      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
            child: HistoryDetailPage(detail: detail),
          ),
        ),
      );
      await t.pumpAndSettle();

      expect(find.text('Booking details'), findsOneWidget);
      expect(find.text('Passenger(s)'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.text('Refund ₹'), findsOneWidget);
      expect(
        find.text('₹1234567890.50 (original verbatim string preserved)'),
        findsOneWidget,
      );
      expect(find.textContaining('HIDDEN_'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'P12-B4-Ext: Detail route leaves SharedPreferences unchanged and preserves B3 stats & rounding',
    (t) async {
      final rows = List<Map<String, dynamic>>.generate(
        8,
        (i) => <String, dynamic>{
          'train': '0000$i',
          'from': 'NDLS',
          'to': 'BCT',
          'date': '2026-12-01',
          'travel_date': '2026-12-20',
          'class': 'SL',
          'status': i == 0 ? 'TICKET_CANCELLED' : 'FAILED',
          'refund': i == 0 ? '777.00' : '999.00',
          'pnr': 'SECRET_PNR_$i',
          'user': 'SECRET_USER_$i',
          'passengers': <Map<String, dynamic>>[
            <String, dynamic>{'name': 'SECRET_PAX_$i'},
          ],
        },
      );
      final encoded = jsonEncode(rows);
      SharedPreferences.setMockInitialValues(<String, Object>{
        'booking_history_v1': encoded,
        'sentinel_key': 'sentinel_value',
      });

      await t.pumpWidget(
        const MaterialApp(home: Scaffold(body: LocalHistoryTile())),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Local bookings (8)'));
      await t.pumpAndSettle();

      // Batch 3 stats + provisional 1/8 rounding (12.5 -> 13%) preserved
      expect(find.text('Total 8'), findsOneWidget);
      expect(find.text('Successful 1'), findsOneWidget);
      expect(find.text('Failed 7'), findsOneWidget);
      expect(find.text('Success Rate 13%'), findsOneWidget);

      await t.tap(find.byKey(const ValueKey<String>('history-detail-1')));
      await t.pumpAndSettle();
      expect(find.text('Booking details'), findsOneWidget);
      expect(find.text('00000'), findsOneWidget);
      expect(find.text('777.00'), findsOneWidget);
      expect(find.textContaining('SECRET_'), findsNothing);

      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Total 8'), findsOneWidget);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), <String>{'booking_history_v1', 'sentinel_key'});
      expect(prefs.getString('booking_history_v1'), encoded);
      expect(prefs.getString('sentinel_key'), 'sentinel_value');
    },
  );
}
