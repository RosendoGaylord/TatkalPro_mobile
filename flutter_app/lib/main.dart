// Reconstructed executable Flutter UI representation of TatkalPro Mobile v1.0.25.
// NOT an exact original source recovery. See ../FEATURE_RECOVERY_MATRIX.md.
//
// P10 fix: uses AppStateController (ChangeNotifier) + ListenableBuilder inside
// EVERY pushed MaterialPageRoute so parent state updates (e.g. picking a station,
// train, mode, or site) immediately reflect in already-pushed routes!
import 'package:flutter/material.dart';

import 'data/catalog_loader.dart';
import 'screens/home_screen.dart';
import 'screens/journey_planner_screen.dart';
import 'screens/live_seats_summary_sheet.dart';
import 'screens/passenger_form_screen.dart';
import 'screens/passengers_screen.dart';
import 'screens/station_picker_screen.dart';
import 'screens/train_search_screen.dart';
import 'state/app_state.dart';

void main() {
  final state = AppStateController(store: InMemorySecureStore());
  runApp(TatkalProRecoveryApp(state: state));
}

/// Root shell aligned with `R7840` / `R8077` (`'TatkalPro'` title).
/// Accepts injected `AppStateController`, `stations`, and `trains` so runtime
/// data and automated test fixtures stay cleanly separated.
class TatkalProRecoveryApp extends StatefulWidget {
  const TatkalProRecoveryApp({
    super.key,
    required this.state,
    this.stations = const <StationEntry>[],
    this.trains = const <TrainEntry>[],
  });

  final AppStateController state;
  final List<StationEntry> stations;
  final List<TrainEntry> trains;

  @override
  State<TatkalProRecoveryApp> createState() => _TatkalProRecoveryAppState();
}

class _TatkalProRecoveryAppState extends State<TatkalProRecoveryApp> {
  void _open(BuildContext ctx, WidgetBuilder builder) {
    Navigator.of(ctx).push(MaterialPageRoute<void>(builder: builder));
  }

  void _openPlanner(BuildContext navCtx) {
    _open(
      navCtx,
      (routeCtx) => ListenableBuilder(
        listenable: widget.state,
        builder: (_, _) => JourneyPlannerScreen(
          bookingMode: widget.state.bookingMode,
          bookingSite: widget.state.bookingSite,
          fromCode: widget.state.fromStation,
          toCode: widget.state.toStation,
          onModeChanged: widget.state.setBookingMode,
          onSiteChanged: widget.state.setBookingSite,
          onPickFrom: () => _open(
            routeCtx,
            (_) => StationPickerScreen(
              fieldKey: 'fromField',
              stations: widget.stations,
              onSelected: (st) => widget.state.setFromStation(st.code),
            ),
          ),
          onPickTo: () => _open(
            routeCtx,
            (_) => StationPickerScreen(
              fieldKey: 'toField',
              stations: widget.stations,
              onSelected: (st) => widget.state.setToStation(st.code),
            ),
          ),
          onOpenTrainSearch: () => _open(
            routeCtx,
            (_) => TrainSearchScreen(
              initialQuery: widget.state.trainNumber,
              trains: widget.trains,
              onTrainSelected: (tr) => widget.state.setTrainSelection(tr),
            ),
          ),
          onOpenSeatsSummary: () => showModalBottomSheet<void>(
            context: routeCtx,
            builder: (_) => LiveSeatsSummarySheet(
              fromCode: widget.state.fromStation,
              toCode: widget.state.toStation,
              trainNumber: widget.state.trainNumber,
              travelClass: widget.state.travelClass,
              quota: widget.state.quota,
              rawAvailability: '',
              onFillAndSave: (tr, cls, q) => widget.state.setTrainSelection(
                tr,
                travelCls: cls,
                q: q,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openPassengers(BuildContext navCtx) {
    _open(
      navCtx,
      (routeCtx) => ListenableBuilder(
        listenable: widget.state,
        builder: (_, _) => PassengersScreen(
          passengers: widget.state.passengers,
          onAdd: () => _open(
            routeCtx,
            (_) => PassengerFormScreen(onSaved: widget.state.addPassenger),
          ),
          onEdit: (idx, existing) => _open(
            routeCtx,
            (_) => PassengerFormScreen(
              isEditing: true,
              initialPassenger: existing,
              onSaved: (updated) => widget.state.updatePassenger(idx, updated),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TatkalPro',
      home: Builder(
        builder: (navCtx) => ListenableBuilder(
          listenable: widget.state,
          builder: (_, _) => HomeScreen(
            hasIrctcAccount: widget.state.hasIrctcAccount,
            passengerCount: widget.state.passengers.length,
            hasPaymentMethod: widget.state.hasPaymentMethod,
            onDestinationTap: (dest) {
              switch (dest) {
                case 'Booking agent':
                  _openPlanner(navCtx);
                case 'Passengers':
                  _openPassengers(navCtx);
                case 'IRCTC account':
                  widget.state.toggleIrctcAccount();
                case 'Payment':
                  widget.state.togglePaymentMethod();
                default:
                  ScaffoldMessenger.of(navCtx).showSnackBar(
                    SnackBar(content: Text('$dest (unrecovered screen)')),
                  );
              }
            },
          ),
        ),
      ),
    );
  }
}
