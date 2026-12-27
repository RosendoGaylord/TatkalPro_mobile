import '../lib/journey_planner.dart';
import '../lib/passenger_and_train_forms.dart';

/// Offline synthetic verification for P8 Batches 1–4 models and validation rules.
/// Uses synthetic test records only (no real passenger data, bookings, or logins).
void main() {
  var checks = 0;
  void expect(bool cond, String label) {
    if (!cond) throw StateError('FAIL: $label');
    checks++;
  }

  // P8 Batch 1: dUg home menu, booking mode/site, readiness checklist, station picker
  expect(homeMenuDestinations.length == 8, 'R8519 has 8 home destinations');
  expect(homeMenuDestinations.first == 'Booking agent', 'R8519 first entry');
  expect(homeMenuDestinations.last == 'Help', 'R8519 last entry');
  expect(BookingMode.manual.wireValue == 'manual', 'R8555 manual');
  expect(BookingMode.auto.wireValue == 'auto', 'R8557 auto');
  expect(BookingSite.irctcOld.unavailableMessage() == null, 'IRCTC OLD supported');
  expect(BookingSite.irctcNew.unavailableMessage() == null, 'IRCTC NEW supported');
  expect(
    BookingSite.railOne.unavailableMessage() ==
        'Booking through RailOne is coming soon. Use IRCTC Old or New site for now.',
    'R8559/R8564 RailOne message',
  );

  final incomplete = buildSetupReadinessChecklist(
    hasIrctcAccount: false,
    passengerCount: 0,
    hasPaymentMethod: false,
  );
  expect(incomplete.length == 3, 'R8535 has 3 readiness items');
  expect(incomplete[0].subtitle == 'Add your IRCTC login', 'R8535 account missing');
  expect(incomplete[1].subtitle == 'Add at least 1 passenger', 'R8535 pax missing');
  expect(incomplete[2].statusLabel == 'Incomplete', 'R8535 payment incomplete');

  final ready = buildSetupReadinessChecklist(
    hasIrctcAccount: true,
    passengerCount: 2,
    hasPaymentMethod: true,
  );
  expect(ready.every((i) => i.ready && i.statusLabel == 'Ready'), 'R8535 all ready');
  expect(ready[1].subtitle == '2 passenger', 'R8535 passenger count text');

  expect(const StationPickerSpec(fieldKey: StationPickerSpec.fromFieldKey, selectedCode: '').displayCode == '—', 'R8572 empty dash');
  expect(const StationPickerSpec(fieldKey: StationPickerSpec.toFieldKey, selectedCode: 'NDLS').displayCode == 'NDLS', 'R8572 populated code');
  expect(StationPickerSpec.iconOrGapLarge == 24.0 && StationPickerSpec.spacingSmall == 12.0, 'R8572 doubles');
  expect(HomeLayoutConstants.r8533TitleSize == 22.0 && HomeLayoutConstants.r8565BodySize == 13.0, 'dUg layout doubles');

  // R8778/R8779 pipe key & R8787 SnackBar guard
  expect(formatPlannerPipeKey(['NDLS', 'BCT', '12952']) == 'NDLS|BCT|12952', 'R8779 pipe key');
  expect(dispatchSnackBar(hasContext: false, message: 'hi') == null, 'R8787 null ctx guard');
  expect(dispatchSnackBar(hasContext: true, message: 'Saved')?.message == 'Saved', 'R8787 emits SnackBar');

  // P8 Batch 2: bHg Passenger form & validation (synthetic test records only)
  expect(PassengerFormSpec.filterNameInput('Test123 User Name ExtraLong') == 'Test User Name E', 'R7061 filter & max 16');
  expect(PassengerFormSpec.validate(fullName: 'A', age: 30) == 'Enter the full name (at least 2 letters)', 'R7063 short name');
  expect(PassengerFormSpec.validate(fullName: 'Test User', age: 0) == 'Enter age between 1 and 125', 'R7063 age 0');
  expect(PassengerFormSpec.validate(fullName: 'Test User', age: 126) == 'Enter age between 1 and 125', 'R7063 age 126');
  expect(PassengerFormSpec.validate(fullName: 'Test User', age: 30) == null, 'R7063 valid synthetic pax');
  expect(PassengerFormSpec.formatSummarySubtitle(age: 30, gender: 'M', berth: 'LB') == 'Age 30 · M · LB', 'R7080 subtitle');
  expect(PassengerFormSpec.cardPaymentModes.contains('CREDIT_CARD') && PassengerFormSpec.cardPaymentModes.contains('EWALLET_CC'), 'R7044 card modes');

  // P8 Batch 2: jIg Train search & coach codes
  expect(verifiedCoachCodes.length == 13 && verifiedCoachCodes.contains('ENG') && verifiedCoachCodes.contains('PC'), 'R7736 13 coach codes');
  expect(TrainSearchSpec.validateTrainNumber('1295') == 'Enter a 5-digit train number', 'R7778 rejects 4 digits');
  expect(TrainSearchSpec.validateTrainNumber('12952') == null, 'R7778 accepts 5 digits');
  final endpoints = TrainSearchSpec.routeEndpoints(sourceCode: 'ndls', destinationCode: 'bct');
  expect(endpoints['source'] == 'NDLS' && endpoints['destination'] == 'BCT', 'R7803 route map');

  // P8 Batch 3 & 4: plugin interfaces & verified APK assets
  expect(AppPluginInterfaces.sharedPreferencesPlugin == 'shared_preferences_android', 'prefs plugin');
  expect(AppPluginInterfaces.geckoViewChannel == 'tatkalpro/geckoview', 'gecko channel');
  expect(verifiedApkAssets.length == 13, '13 verified flutter_assets/tpext entries');
  expect(verifiedApkAssets['assets/flutter_assets/assets/stations.txt'] == 134573, 'stations.txt size');
  expect(verifiedApkAssets['assets/flutter_assets/assets/trains.txt'] == 197402, 'trains.txt size');

  print('PASS $checks P8 Batch 1-4 checks (synthetic offline models)');
}
