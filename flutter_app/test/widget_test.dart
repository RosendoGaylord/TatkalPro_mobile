import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatkalpro_recovery/data/catalog_loader.dart';
import 'package:tatkalpro_recovery/main.dart';
import 'package:tatkalpro_recovery/screens/home_screen.dart';
import 'package:tatkalpro_recovery/screens/journey_planner_screen.dart';
import 'package:tatkalpro_recovery/screens/live_seats_summary_sheet.dart';
import 'package:tatkalpro_recovery/screens/passenger_form_screen.dart';
import 'package:tatkalpro_recovery/screens/station_picker_screen.dart';
import 'package:tatkalpro_recovery/screens/train_search_screen.dart';
import 'package:tatkalpro_recovery/state/app_state.dart';

import 'fixtures/synthetic_catalog.dart';

void main() {
  test('CatalogLoader parses CODE|Name stations and NUMBER|Name trains', () {
    final st = CatalogLoader.parseStations(
      'NDLS|New Delhi (synthetic)\n\nBCT|Mumbai Central (synthetic)\n',
    );
    expect(st.length, 2);
    expect(CatalogLoader.filterStations(st, 'bct').single.code, 'BCT');

    final tr = CatalogLoader.parseTrains(
      '12952|Synthetic Express A\n12627|Synthetic Express B\n',
    );
    expect(tr.length, 2);
    expect(CatalogLoader.filterTrains(tr, 'express b').single.number, '12627');
  });

  test('AppStateController saves and restores cfg_secure across restart', () {
    final fixtureStore = InMemorySecureStore();
    final session1 = AppStateController(store: fixtureStore);
    session1.setFromStation('NDLS');
    session1.setToStation('BCT');
    session1.setBookingMode('auto');
    session1.setBookingSite('IRCTC OLD');
    session1.setTrainSelection('12952', travelCls: '2A', q: 'GN');
    session1.addPassenger(
      const RecoveredPassenger(
        fullName: 'Test User',
        age: 31,
        gender: 'M',
        berth: 'LB',
        catering: 'V',
      ),
    );
    expect(
      fixtureStore.lastOptions?['keyCipherAlgorithm'],
      'RSA_ECB_PKCS1Padding',
    );

    // Simulated restart: brand new controller instance reading same store
    final session2 = AppStateController(store: fixtureStore);
    session2.restore();
    expect(session2.fromStation, 'NDLS');
    expect(session2.toStation, 'BCT');
    expect(session2.bookingMode, 'auto');
    expect(session2.bookingSite, 'IRCTC OLD');
    expect(session2.trainNumber, '12952');
    expect(session2.travelClass, '2A');
    expect(session2.quota, 'GN');
    expect(session2.passengers.length, 1);
    expect(session2.passengers.first.fullName, 'Test User');
  });

  testWidgets('HomeScreen renders 8 destinations and readiness states',
      (tester) async {
    String? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          hasIrctcAccount: false,
          passengerCount: 0,
          hasPaymentMethod: true,
          onDestinationTap: (d) => tapped = d,
        ),
      ),
    );
    expect(find.text('TatkalPro'), findsWidgets);
    expect(find.text('Add your IRCTC login'), findsOneWidget);
    expect(find.text('Add at least 1 passenger'), findsOneWidget);
    for (final dest in HomeScreen.destinations) {
      final f = find.byKey(Key('menu_$dest'));
      await tester.scrollUntilVisible(
        f,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(f, findsOneWidget);
    }
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu_Booking agent')),
      -120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('menu_Booking agent')));
    expect(tapped, 'Booking agent');
  });

  testWidgets('JourneyPlannerScreen handles mode, RailOne notice, and stations',
      (tester) async {
    var mode = 'manual';
    var site = 'IRCTC NEW';
    await tester.pumpWidget(
      MaterialApp(
        home: JourneyPlannerScreen(
          bookingMode: mode,
          bookingSite: site,
          fromCode: '',
          toCode: 'NDLS',
          onModeChanged: (m) => mode = m,
          onSiteChanged: (s) => site = s,
          onPickFrom: () {},
          onPickTo: () {},
          onOpenTrainSearch: () {},
          onOpenSeatsSummary: () {},
        ),
      ),
    );
    expect(find.text('—'), findsOneWidget);
    expect(find.text('NDLS'), findsOneWidget);
    await tester.tap(find.text('auto'));
    expect(mode, 'auto');
    await tester.tap(find.text('RailOne'));
    await tester.pump();
    expect(
      find.text(
        'Booking through RailOne is coming soon. Use IRCTC Old or New site for now.',
      ),
      findsOneWidget,
    );
    expect(site, 'IRCTC NEW');
  });

  testWidgets('PassengerFormScreen enforces R7061 filter and R7063 validation',
      (tester) async {
    RecoveredPassenger? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: PassengerFormScreen(onSaved: (p) => saved = p),
      ),
    );
    await tester.enterText(find.byKey(const Key('paxNameField')), 'A1');
    await tester.tap(find.byKey(const Key('paxSubmitBtn')));
    await tester.pump();
    expect(
      find.text('Enter the full name (at least 2 letters)'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const Key('paxNameField')),
      'Test99 User Name ExtraLong',
    );
    await tester.enterText(find.byKey(const Key('paxAgeField')), '130');
    await tester.tap(find.byKey(const Key('paxSubmitBtn')));
    await tester.pump();
    expect(find.text('Enter age between 1 and 125'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('paxAgeField')), '30');
    await tester.tap(find.byKey(const Key('paxSubmitBtn')));
    await tester.pump();
    expect(saved?.fullName, 'Test User Name E');
    expect(saved?.age, 30);
  });

  testWidgets('TrainSearchScreen validates 5-digit number and shows 13 coaches',
      (tester) async {
    String? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: TrainSearchScreen(
          trains: syntheticTestTrains,
          onTrainSelected: (t) => picked = t,
        ),
      ),
    );
    for (final code in TrainSearchScreen.coachCodes) {
      expect(find.text(code), findsOneWidget);
    }
    await tester.enterText(find.byKey(const Key('trainSearchField')), '1295');
    await tester.tap(find.byKey(const Key('trainSubmitBtn')));
    await tester.pump();
    expect(find.text('Enter a 5-digit train number'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('trainSearchField')), '12952');
    await tester.tap(find.byKey(const Key('trainSubmitBtn')));
    await tester.pump();
    expect(picked, '12952');
  });

  testWidgets('StationPickerScreen filters synthetic stations and returns choice',
      (tester) async {
    StationEntry? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: StationPickerScreen(
          fieldKey: 'fromField',
          stations: syntheticTestStations,
          onSelected: (s) => selected = s,
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('stationFilterField')), 'bct');
    await tester.pump();
    expect(find.text('NDLS'), findsNothing);
    await tester.tap(find.text('BCT'));
    expect(selected?.code, 'BCT');
  });

  testWidgets('LiveSeatsSummarySheet displays 3 tiles and pops before save',
      (tester) async {
    String? filled;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showModalBottomSheet<void>(
                context: ctx,
                builder: (_) => LiveSeatsSummarySheet(
                  fromCode: 'NDLS',
                  toCode: 'BCT',
                  trainNumber: '12952',
                  travelClass: '3A',
                  quota: '',
                  rawAvailability: 'AVAILABLE-0024', // synthetic test input
                  onFillAndSave: (tr, cl, q) => filled = '$tr:$cl:$q',
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('NDLS → BCT · 12952'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('AVL 24'), findsOneWidget);
    await tester.tap(find.byKey(const Key('useSeatSelectionBtn')));
    await tester.pumpAndSettle();
    expect(filled, '12952:3A:');
    expect(find.text('NDLS → BCT · 12952'), findsNothing);
  });

  testWidgets(
      'Integration: pushed JourneyPlannerScreen immediately updates after station & train selection',
      (tester) async {
    final state = AppStateController(store: InMemorySecureStore());
    await tester.pumpWidget(
      TatkalProRecoveryApp(
        state: state,
        stations: syntheticTestStations,
        trains: syntheticTestTrains,
      ),
    );
    await tester.tap(find.byKey(const Key('menu_Booking agent')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, '—'), findsNWidgets(2));

    // Pick FROM station -> pop -> MUST immediately display 'NDLS' in already-pushed route!
    await tester.tap(find.byKey(const Key('fromField')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('NDLS'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, 'NDLS'), findsOneWidget);

    // Pick TO station -> pop -> MUST immediately display 'BCT'
    await tester.tap(find.byKey(const Key('toField')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BCT'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, 'BCT'), findsOneWidget);

    // Select train via catalog search -> pop -> state updated
    await tester.tap(find.text('Train number or name'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('trainSearchField')), 'Express B');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('trainResult_12627')));
    await tester.pumpAndSettle();
    expect(state.trainNumber, '12627');

    // Back navigation returns to HomeScreen
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('menu_Booking agent')), findsOneWidget);
  });

  testWidgets('Integration: Passenger add, edit, persist & Home readiness update',
      (tester) async {
    final store = InMemorySecureStore();
    final state = AppStateController(store: store);
    await tester.pumpWidget(TatkalProRecoveryApp(state: state));
    await tester.tap(find.byKey(const Key('menu_Passengers')));
    await tester.pumpAndSettle();
    expect(find.text('Add at least 1 passenger'), findsOneWidget);

    // Add passenger
    await tester.tap(find.byKey(const Key('addPaxFab')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('paxNameField')), 'Sample One');
    await tester.enterText(find.byKey(const Key('paxAgeField')), '29');
    await tester.tap(find.byKey(const Key('paxSubmitBtn')));
    await tester.pumpAndSettle();
    expect(find.text('Sample One'), findsOneWidget);
    expect(find.text('Age 29 · M · LB · Veg'), findsOneWidget);

    // Edit existing passenger
    await tester.tap(find.byKey(const Key('paxRow_0')));
    await tester.pumpAndSettle();
    expect(find.text('Edit Passenger'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('paxNameField')), 'Sample Two');
    await tester.enterText(find.byKey(const Key('paxAgeField')), '34');
    await tester.tap(find.byKey(const Key('paxSubmitBtn')));
    await tester.pumpAndSettle();
    expect(find.text('Sample Two'), findsOneWidget);
    expect(find.text('Age 34 · M · LB · Veg'), findsOneWidget);

    // Back to Home -> readiness card shows '1 passenger'
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 passenger'), findsOneWidget);
    expect(state.passengers.single.age, 34);
  });

  testWidgets('Integration: JourneyPlanner mode/site updates rebuild immediately',
      (tester) async {
    final state = AppStateController(store: InMemorySecureStore());
    await tester.pumpWidget(TatkalProRecoveryApp(state: state));
    await tester.tap(find.byKey(const Key('menu_Booking agent')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('auto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('IRCTC OLD'));
    await tester.pumpAndSettle();
    expect(state.bookingMode, 'auto');
    expect(state.bookingSite, 'IRCTC OLD');
    final chip = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'auto'));
    expect(chip.selected, isTrue);
  });
}
