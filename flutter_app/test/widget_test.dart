import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatkalpro_recovery/main.dart';
import 'package:tatkalpro_recovery/screens/home_screen.dart';
import 'package:tatkalpro_recovery/screens/journey_planner_screen.dart';
import 'package:tatkalpro_recovery/screens/live_seats_summary_sheet.dart';
import 'package:tatkalpro_recovery/screens/passenger_form_screen.dart';
import 'package:tatkalpro_recovery/screens/station_picker_screen.dart';
import 'package:tatkalpro_recovery/screens/train_search_screen.dart';

void main() {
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
        home: TrainSearchScreen(onTrainSelected: (t) => picked = t),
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
          stations: const <StationEntry>[
            StationEntry(code: 'NDLS', name: 'New Delhi (synthetic)'),
            StationEntry(code: 'BCT', name: 'Mumbai Central (synthetic)'),
          ],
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
                  rawAvailability: 'AVAILABLE-0024',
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
    expect(find.text('Class'), findsOneWidget);
    expect(find.text('Quota'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('Seats'), findsOneWidget);
    expect(find.text('AVL 24'), findsOneWidget);
    await tester.tap(find.byKey(const Key('useSeatSelectionBtn')));
    await tester.pumpAndSettle();
    expect(filled, '12952:3A:');
    expect(find.text('NDLS → BCT · 12952'), findsNothing);
  });

  testWidgets('TatkalProRecoveryApp navigates from Home to Booking agent',
      (tester) async {
    await tester.pumpWidget(const TatkalProRecoveryApp());
    await tester.tap(find.text('Booking agent'));
    await tester.pumpAndSettle();
    expect(find.text('Select station'), findsOneWidget);
    expect(find.text('Check code'), findsOneWidget);
  });
}
