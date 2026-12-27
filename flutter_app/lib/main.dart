// Reconstructed executable Flutter UI representation of TatkalPro Mobile v1.0.25.
// NOT an exact original source recovery. See ../P9_BASELINE.md & ../P9_INVENTORY.md.
import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/journey_planner_screen.dart';
import 'screens/live_seats_summary_sheet.dart';
import 'screens/passenger_form_screen.dart';
import 'screens/station_picker_screen.dart';
import 'screens/train_search_screen.dart';

void main() {
  runApp(const TatkalProRecoveryApp());
}

/// Root shell aligned with `R7840` / `R8077` (`'TatkalPro'` title).
class TatkalProRecoveryApp extends StatefulWidget {
  const TatkalProRecoveryApp({super.key});

  @override
  State<TatkalProRecoveryApp> createState() => _TatkalProRecoveryAppState();
}

class _TatkalProRecoveryAppState extends State<TatkalProRecoveryApp> {
  bool _hasIrctcAccount = false;
  bool _hasPaymentMethod = false;
  String _bookingMode = 'manual';
  String _bookingSite = 'IRCTC NEW';
  String _fromStation = '';
  String _toStation = '';
  String _trainNumber = '';
  String _travelClass = '3A';
  String _quota = 'TQ';
  final List<RecoveredPassenger> _passengers = <RecoveredPassenger>[];

  static const List<StationEntry> _syntheticStations = <StationEntry>[
    StationEntry(code: 'NDLS', name: 'New Delhi (synthetic)'),
    StationEntry(code: 'BCT', name: 'Mumbai Central (synthetic)'),
    StationEntry(code: 'SBC', name: 'KSR Bengaluru (synthetic)'),
    StationEntry(code: 'HWH', name: 'Howrah Jn (synthetic)'),
  ];

  void _open(BuildContext ctx, Widget screen) {
    Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TatkalPro',
      home: Builder(
        builder: (navCtx) => HomeScreen(
          hasIrctcAccount: _hasIrctcAccount,
          passengerCount: _passengers.length,
          hasPaymentMethod: _hasPaymentMethod,
          onDestinationTap: (dest) {
            switch (dest) {
              case 'Booking agent':
                _open(
                  navCtx,
                  JourneyPlannerScreen(
                    bookingMode: _bookingMode,
                    bookingSite: _bookingSite,
                    fromCode: _fromStation,
                    toCode: _toStation,
                    onModeChanged: (m) => setState(() => _bookingMode = m),
                    onSiteChanged: (s) => setState(() => _bookingSite = s),
                    onPickFrom: () => _open(
                      navCtx,
                      StationPickerScreen(
                        fieldKey: 'fromField',
                        stations: _syntheticStations,
                        onSelected: (st) =>
                            setState(() => _fromStation = st.code),
                      ),
                    ),
                    onPickTo: () => _open(
                      navCtx,
                      StationPickerScreen(
                        fieldKey: 'toField',
                        stations: _syntheticStations,
                        onSelected: (st) =>
                            setState(() => _toStation = st.code),
                      ),
                    ),
                    onOpenTrainSearch: () => _open(
                      navCtx,
                      TrainSearchScreen(
                        initialQuery: _trainNumber,
                        onTrainSelected: (trainNo) =>
                            setState(() => _trainNumber = trainNo),
                      ),
                    ),
                    onOpenSeatsSummary: () => showModalBottomSheet<void>(
                      context: navCtx,
                      builder: (_) => LiveSeatsSummarySheet(
                        fromCode: _fromStation.isEmpty ? 'NDLS' : _fromStation,
                        toCode: _toStation.isEmpty ? 'BCT' : _toStation,
                        trainNumber: _trainNumber.isEmpty ? '12952' : _trainNumber,
                        travelClass: _travelClass,
                        quota: _quota,
                        rawAvailability: 'AVAILABLE-0024',
                        onFillAndSave: (tr, cls, q) {
                          setState(() {
                            _trainNumber = tr;
                            _travelClass = cls;
                            _quota = q;
                          });
                        },
                      ),
                    ),
                  ),
                );
              case 'Passengers':
                _open(
                  navCtx,
                  PassengerFormScreen(
                    onSaved: (p) => setState(() => _passengers.add(p)),
                  ),
                );
              case 'IRCTC account':
                setState(() => _hasIrctcAccount = !_hasIrctcAccount);
              case 'Payment':
                setState(() => _hasPaymentMethod = !_hasPaymentMethod);
              default:
                ScaffoldMessenger.of(navCtx).showSnackBar(
                  SnackBar(content: Text('$dest (unrecovered screen)')),
                );
            }
          },
        ),
      ),
    );
  }
}
