import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatkalpro_recovery/data/catalog_loader.dart';
import 'package:tatkalpro_recovery/domain/recovered_models.dart';
import 'package:tatkalpro_recovery/main.dart';
import 'package:tatkalpro_recovery/platform/native_adapters.dart';
import 'package:tatkalpro_recovery/screens/cancel_pnr_screen.dart';
import 'package:tatkalpro_recovery/screens/help_guide_screen.dart';
import 'package:tatkalpro_recovery/screens/licence_info_screen.dart';
import 'package:tatkalpro_recovery/screens/live_seats_summary_sheet.dart';
import 'package:tatkalpro_recovery/screens/passenger_form_screen.dart';
import 'package:tatkalpro_recovery/screens/passengers_screen.dart';
import 'package:tatkalpro_recovery/screens/payment_method_screen.dart';
import 'package:tatkalpro_recovery/screens/pnr_lookup_screen.dart';
import 'package:tatkalpro_recovery/screens/update_install_dialog.dart';
import 'package:tatkalpro_recovery/state/app_state.dart';

import 'fixtures/synthetic_catalog.dart';

class _RecordingLauncher implements ExternalLauncher {
  final List<String> opened = <String>[];

  @override
  Future<bool> openPublicHttpsUrl(String url) async {
    opened.add(url);
    return true;
  }
}

class _FakeVersionProvider implements AppVersionProvider {
  @override
  Future<({String version, String buildNumber})> getVersion() async =>
      (version: '1.0.25', buildNumber: '517805');
}

void main() {
  test('P11-B1: Async device persistence, legacy cfg migration, and tp_license_v1 untouched',
      () async {
    final asyncSec = InMemoryAsyncSecureStore();
    final prefs = InMemoryPreferencesStore();
    asyncSec.data[RecoveredStorageSchema.licenseKey] = 'preserved-sentinel';
    asyncSec.data[RecoveredStorageSchema.legacySettingsKey] = jsonEncode(
      <String, Object?>{
        'f': 'cstm',
        't': 'ald',
        'dd': '2026-12-30',
        'tr': '12952',
        'cl': '2A',
        'q': 'PT',
        'md': 'auto',
        'wv': 'OLD',
        'pm': 'PAYTM',
        'sd': 99, // clamps to 59
        'pax': <Map<String, Object?>>[
          <String, Object?>{
            'name': 'Synthetic One',
            'age': 32,
            'gender': 'F',
            'berth': 'SL',
            'catering': 'N', // legacy short code -> Non-Veg
          },
        ],
      },
    );

    final ctrl = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: asyncSec,
      preferencesStore: prefs,
    );
    await ctrl.initFromDevice();

    // Legacy cfg migrated -> cfg_secure and removed
    expect(asyncSec.data.containsKey(RecoveredStorageSchema.legacySettingsKey), isFalse);
    expect(asyncSec.data.containsKey(RecoveredStorageSchema.settingsKey), isTrue);
    expect(asyncSec.data[RecoveredStorageSchema.licenseKey], 'preserved-sentinel');

    // Verified R06822 / R08771 / sd clamp / R7061 catering normalization
    expect(ctrl.fromStation, 'CSMT');
    expect(ctrl.toStation, 'PRYJ');
    expect(ctrl.journeyDate, '2026-12-30');
    expect(ctrl.bookingMode, 'auto');
    expect(ctrl.bookingSite, 'IRCTC OLD');
    expect(ctrl.paymentProvider, 'PHONEPE');
    expect(ctrl.scheduleDelay, 59);
    expect(ctrl.passengers.single.berth, 'SL');
    expect(ctrl.passengers.single.catering, 'Non-Veg');

    // extra_trains dedup + 200 cap (R17496 / R08897)
    for (var i = 0; i < 205; i++) {
      ctrl.saveExtraTrain('${10000 + i}', 'Synthetic Train $i');
    }
    ctrl.setTrainSelection('10005', trainName: 'Updated Synthetic 5');
    await ctrl.flush();
    final storedExtra = await prefs.readStringList(RecoveredStorageSchema.extraTrainsKey);
    expect(storedExtra.length, 200);
    expect(storedExtra.first, '10005|Updated Synthetic 5');
  });

  test('P11-B1: Max 6 passengers enforcement, removePassenger & JS serializer', () {
    final store = InMemorySecureStore();
    final ctrl = AppStateController(store: store);
    for (var i = 1; i <= 6; i++) {
      expect(
        ctrl.addPassenger(
          RecoveredPassenger(
            fullName: 'Pax $i',
            age: 20 + i,
            gender: 'M',
            berth: 'LB',
            catering: 'Veg',
          ),
        ),
        isTrue,
      );
    }
    expect(
      ctrl.addPassenger(
        const RecoveredPassenger(
          fullName: 'Pax 7',
          age: 27,
          gender: 'F',
          berth: 'UB',
          catering: 'Jain Meal',
        ),
      ),
      isFalse,
    );
    expect(ctrl.passengers.length, 6);
    ctrl.removePassenger(0);
    expect(ctrl.passengers.length, 5);
    expect(
      PassengerJsFormatter.withExpandedGender(
        name: 'Test',
        age: '30',
        genderCode: 'F',
        berth: 'SL',
        catering: 'Jain Meal',
      ),
      '{name:"Test",age:"30",gender:"Female",berth:"SL",catering:"Jain Meal"}',
    );
  });

  test('P11-B2: CatalogLoader verifies locally staged real APK assets when present', () {
    final stFile = File('assets/stations.txt');
    final trFile = File('assets/trains.txt');
    if (stFile.existsSync() && trFile.existsSync()) {
      final st = CatalogLoader.parseStations(stFile.readAsStringSync());
      final tr = CatalogLoader.parseTrains(trFile.readAsStringSync());
      expect(st.length, 8989);
      expect(tr.length, 6176);
      final merged = CatalogLoader.mergeTrains(tr, <String>['99999|Custom Extra']);
      expect(merged.first.number, '99999');
      expect(merged.length, 6177);
    } else {
      // Public CI checkout without raw APK assets: verify graceful merge on synthetic list
      final merged = CatalogLoader.mergeTrains(
        syntheticTestTrains,
        <String>['12627|Override Express', '99999|Custom Extra'],
      );
      expect(merged.first.number, '12627');
      expect(merged.first.name, 'Override Express');
      expect(merged.length, syntheticTestTrains.length + 1);
    }
  });

  test('P11-B3: Domain helpers (PnrRules, UpiAmountParser, NativeChannelContracts)', () {
    expect(PnrRules.isValidPnr('1234567890'), isTrue);
    expect(PnrRules.isValidPnr('12345'), isFalse);
    expect(PnrRules.classifyStatus('CNF/B2/42'), 'CNF');
    expect(PnrRules.classifyStatus('RAC 12'), 'RAC');
    expect(PnrRules.classifyStatus('RLWL/5'), 'WL');
    expect(PnrRules.classifyStatus('CAN/MOD'), 'CAN');
    expect(UpiAmountParser.extractAmount('upi://pay?pa=x@y&am=450.00'), '450.00');
    expect(UpiAmountParser.extractAmount('upi://pay?pa=x@y&amt=99.5'), '99.5');
    expect(NativeChannelContracts.railHelperMethods.length, 13);
    expect(NativeChannelContracts.railHelperMethods, contains('paytmShare'));
  });

  testWidgets('P11-B3: LiveSeatsSummarySheet uses exact binary-recovered R8853 ARGB colors',
      (tester) async {
    Future<void> pumpWith(String raw, Color expectedBg, Color expectedFg) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LiveSeatsSummarySheet(
              fromCode: 'NDLS',
              toCode: 'BCT',
              trainNumber: '12952',
              travelClass: '3A',
              quota: 'TQ',
              rawAvailability: raw,
              onFillAndSave: (_, _, _) {},
            ),
          ),
        ),
      );
      final container = tester.widget<Container>(find.byKey(const Key('seatTile_Seats')));
      final deco = container.decoration as BoxDecoration;
      expect(deco.color, expectedBg);
      final text = tester.widget<Text>(find.text(LiveSeatsSummarySheet.normalizeSeats(raw)));
      expect(text.style?.color, expectedFg);
    }

    await pumpWith('AVAILABLE-0024', const Color(0xFFE3F6EA), const Color(0xFF166534));
    await pumpWith('WL/12', const Color(0xFFFFF1E0), const Color(0xFF9A3412));
    await pumpWith('REGRET', const Color(0xFFFDE8E8), const Color(0xFF991B1B));
    await pumpWith('', const Color(0xFFF6F8FC), const Color(0xFF14213D));
  });

  testWidgets('P11-B3: PassengerFormScreen exposes all 6 R7061 berths & 6 catering options',
      (tester) async {
    RecoveredPassenger? saved;
    await tester.pumpWidget(
      MaterialApp(home: PassengerFormScreen(onSaved: (p) => saved = p)),
    );
    expect(PassengerFormOptions.berthCodes, <String>['LB', 'MB', 'UB', 'SL', 'SU', 'NO']);
    expect(PassengerFormOptions.cateringOptions.length, 6);

    await tester.enterText(find.byKey(const Key('paxNameField')), 'Synthetic Name');
    await tester.enterText(find.byKey(const Key('paxAgeField')), '40');
    await tester.tap(find.byKey(const Key('paxBerthDropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SL').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('paxCateringDropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jain Meal').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('paxSubmitBtn')));
    await tester.pumpAndSettle();
    expect(saved?.berth, 'SL');
    expect(saved?.catering, 'Jain Meal');
  });

  testWidgets('P11-B3: PassengersScreen delete button and max-6 notice', (tester) async {
    var deletedIdx = -1;
    final pax = List<RecoveredPassenger>.generate(
      6,
      (i) => RecoveredPassenger(
        fullName: 'Pax $i',
        age: 25,
        gender: 'M',
        berth: 'LB',
        catering: 'Veg',
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PassengersScreen(
          passengers: pax,
          onAdd: () {},
          onEdit: (_, _) {},
          onDelete: (idx) => deletedIdx = idx,
        ),
      ),
    );
    expect(find.text('Passengers (6/6)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('addPaxFab')));
    await tester.pump();
    expect(find.text('Maximum 6 passengers allowed'), findsOneWidget);
    await tester.tap(find.byKey(const Key('deletePaxBtn_0')));
    expect(deletedIdx, 0);
  });

  testWidgets('P11-B3: PnrLookupScreen validates 10 digits and classifies CNF result',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PnrLookupScreen(
          onLookupRequested: (pnr) async => 'CNF/B1/14',
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('pnrInputField')), '12345');
    await tester.tap(find.byKey(const Key('pnrLookupBtn')));
    await tester.pump();
    expect(find.text(PnrRules.tenDigitError), findsOneWidget);

    await tester.enterText(find.byKey(const Key('pnrInputField')), '1234567890');
    await tester.tap(find.byKey(const Key('pnrLookupBtn')));
    await tester.pumpAndSettle();
    expect(find.text('CNF/B1/14'), findsOneWidget);
    expect(find.text('Bucket: CNF'), findsOneWidget);
  });

  testWidgets('P11-B3: CancelPnrScreen supports partial & all selection confirmation',
      (tester) async {
    String? confirmed;
    await tester.pumpWidget(
      MaterialApp(
        home: CancelPnrScreen(
          pnr: '1234567890',
          passengerNames: const <String>['Alpha', 'Beta'],
          refundShown: '500',
          onConfirmCancel: (v) => confirmed = v,
        ),
      ),
    );
    expect(find.text('All 2 passengers'), findsOneWidget);
    await tester.tap(find.byKey(const Key('cancelPax_1')));
    await tester.pump();
    expect(find.text('Only: Alpha'), findsOneWidget);
    await tester.tap(find.byKey(const Key('reviewCancelPnrBtn')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Refund shown: ₹500'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirmCancelPnrBtn')));
    await tester.pumpAndSettle();
    expect(confirmed, '0');
  });

  testWidgets('P11-B3: Payment, Licence, Help, Update screens & Home integration',
      (tester) async {
    final launcher = _RecordingLauncher();
    final asyncSec = InMemoryAsyncSecureStore();
    final prefs = InMemoryPreferencesStore();
    final state = AppStateController(
      store: InMemorySecureStore(),
      asyncSecureStore: asyncSec,
      preferencesStore: prefs,
    );
    await tester.pumpWidget(
      TatkalProRecoveryApp(
        state: state,
        stations: syntheticTestStations,
        trains: syntheticTestTrains,
        launcher: launcher,
        versionProvider: _FakeVersionProvider(),
      ),
    );

    // Payment normalization via UI
    await tester.tap(find.byKey(const Key('menu_Payment')));
    await tester.pumpAndSettle();
    expect(find.byType(PaymentMethodScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('paymentProviderDropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PAYTM').last);
    await tester.pumpAndSettle();
    expect(find.text('Saved as: PHONEPE · Group: UPI'), findsOneWidget);
    await tester.tap(find.byKey(const Key('savePaymentBtn')));
    await tester.pumpAndSettle();
    expect(state.hasPaymentMethod, isTrue);
    expect(state.paymentProvider, 'PHONEPE');

    // Licence screen preserves tp_license_v1 and uses launcher
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu_Licence')),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('menu_Licence')));
    await tester.pumpAndSettle();
    expect(find.byType(LicenceInfoScreen), findsOneWidget);
    expect(find.text('1.0.25+517805'), findsOneWidget);
    await tester.tap(find.byKey(const Key('openBuySiteBtn')));
    await tester.pump();
    expect(launcher.opened, contains(PublicAppLinks.buyBaseUrl));
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Help screen + Update dialog preview
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu_Help')),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('menu_Help')));
    await tester.pumpAndSettle();
    expect(find.byType(HelpGuideScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('openHowToUrlTile')));
    await tester.pump();
    expect(launcher.opened, contains(PublicAppLinks.howToUrl));
    await tester.tap(find.byKey(const Key('openUpdateDialogTile')));
    await tester.pumpAndSettle();
    expect(find.byType(UpdateInstallDialog), findsOneWidget);
    expect(find.text(UpdatePromptStrings.unknownAppsMessage), findsOneWidget);
    await tester.tap(find.byKey(const Key('updateDialogActionBtn')));
    await tester.pumpAndSettle();

    // Confirm persistence flushed cleanly to async store
    await state.flush();
    expect(asyncSec.data.containsKey(RecoveredStorageSchema.settingsKey), isTrue);
  });
}
