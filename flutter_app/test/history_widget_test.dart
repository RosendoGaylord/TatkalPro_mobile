import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatkalpro_recovery/history/local_history_tile.dart';

void main() {
  Future<void> mount(
    WidgetTester t,
    Future<String?> Function(String) read,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: LocalHistoryTile(reader: read)),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('Empty local history', (t) async {
    await mount(t, (_) async => null);
    expect(find.text('No local bookings'), findsOneWidget);
  });
  testWidgets('Malformed batch is isolated', (t) async {
    await mount(t, (_) async => '[{},{"train":1}]');
    expect(find.text('Saved history format not recognized'), findsOneWidget);
  });
  testWidgets('Retry after failed local read', (t) async {
    var n = 0;
    await mount(t, (_) async {
      if (n++ == 0) throw StateError('test');
      return '[]';
    });
    await t.tap(find.text('Retry'));
    await t.pumpAndSettle();
    expect(find.text('No local bookings'), findsOneWidget);
  });
  testWidgets(
    'Saved rows preserve duplicates and leading zeros, hide identifiers',
    (t) async {
      const row =
          '{"train":"00851","from":"A","to":"B","pnr":"0000000000","user":"HIDDEN","passengers":[{"name":"SAMPLE"}]}';
      String? key;
      await mount(t, (k) async {
        key = k;
        return '[$row,$row]';
      });
      expect(key, 'booking_history_v1');
      await t.tap(find.text('Local bookings (2)'));
      await t.pumpAndSettle();
      expect(find.textContaining('00851'), findsNWidgets(2));
      for (final x in ['0000000000', 'HIDDEN', 'SAMPLE']) {
        expect(find.textContaining(x), findsNothing);
      }
    },
  );
}
