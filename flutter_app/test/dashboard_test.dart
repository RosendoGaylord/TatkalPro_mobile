import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tatkalpro_recovery/main.dart';
import 'package:tatkalpro_recovery/state/app_state.dart';

void main() {
  test(
    'Swap and wallet changes survive restore without displacing account',
    () async {
      final store = InMemorySecureStore();
      final s = AppStateController(
        store: store,
        asyncSecureStore: InMemoryAsyncSecureStore(),
      );
      s.setFromStation('AAA');
      s.setToStation('BBB');
      expect(s.saveAccount('sample', 'demo', 'IRCTC OLD'), isTrue);
      s.swapStations();
      s.setPaymentPreferences(provider: 'GOOGLEPAY', mode: 'QR', wallet: true);
      await s.flush();
      final restored = AppStateController(store: store)..restore();
      expect(
        [
          restored.fromStation,
          restored.toStation,
          restored.walletFlag,
          restored.accountName,
          restored.bookingSite,
          restored.upiMode,
        ],
        ['BBB', 'AAA', true, 'sample', 'IRCTC OLD', 'QR'],
      );
    },
  );
  testWidgets('Five tabs and agent route share the planner', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = AppStateController(store: InMemorySecureStore());
    await tester.pumpWidget(
      TatkalProRecoveryApp(
        state: s,
        dashboard: true,
        agent: (_) => const Scaffold(body: Text('Local session')),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> press(String t) async {
      final f = find.text(t).first;
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await press('General');
    expect(s.quota, 'GENERAL');
    await press('Live Seats');
    expect(find.text('No board yet'), findsOneWidget);
    await press('My Bookings');
    expect(find.text('Total'), findsOneWidget);
    await press('You');
    expect(find.text('Browser mode'), findsOneWidget);
    await press('Menu');
    expect(find.text('Check for updates'), findsOneWidget);
    await press('Home');
    await press('Start now');
    expect(find.text('Local session'), findsOneWidget);
  });
}
