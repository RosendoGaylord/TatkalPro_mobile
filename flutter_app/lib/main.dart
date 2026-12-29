// Reconstructed executable Flutter UI representation of TatkalPro Mobile v1.0.25.
// NOT an exact original source recovery. See ../FEATURE_RECOVERY_MATRIX.md.
//
// P11 wiring:
// - Runtime `main()` binds real Android storage adapters (`FlutterSecureStorageAdapter`
//   + `SharedPreferencesAdapter` for `extra_trains`), `UrlLauncherAdapter`, and
//   `PackageInfoAdapter`, and loads staged `assets/stations.txt` & `assets/trains.txt`
//   via `CatalogLoader.loadBundledCatalog()` (graceful empty list if unstaged).
// - Automated tests inject `InMemorySecureStore` / `InMemoryPreferencesStore` and
//   explicit `synthetic_catalog.dart` fixtures so runtime and test data stay separate.
import 'package:flutter/material.dart';

import 'dashboard.dart';
import 'data/catalog_loader.dart';
import 'history/local_history_tile.dart';
import 'platform/native_adapters.dart';
import 'screens/cancel_pnr_screen.dart';
import 'screens/help_guide_screen.dart';
import 'screens/home_screen.dart';
import 'screens/journey_planner_screen.dart';
import 'screens/licence_info_screen.dart';
import 'screens/live_seats_summary_sheet.dart';
import 'screens/passenger_form_screen.dart';
import 'screens/passengers_screen.dart';
import 'screens/payment_method_screen.dart';
import 'screens/pnr_lookup_screen.dart';
import 'screens/station_picker_screen.dart';
import 'screens/train_search_screen.dart';
import 'screens/update_install_dialog.dart';
import 'state/app_state.dart';

Future<void> main() => launchRecovery();

Future<void> launchRecovery({WidgetBuilder? agent}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppStateController(
    store: InMemorySecureStore(),
    asyncSecureStore: FlutterSecureStorageAdapter(),
    preferencesStore: SharedPreferencesAdapter(),
  );
  await state.initFromDevice();
  final catalog = await CatalogLoader.loadBundledCatalog();
  runApp(
    TatkalProRecoveryApp(
      state: state,
      dashboard: true,
      agent: agent,
      stations: catalog.stations,
      trains: catalog.trains,
      launcher: const UrlLauncherAdapter(),
      versionProvider: const PackageInfoAdapter(),
    ),
  );
}

class _NoopLauncher implements ExternalLauncher {
  const _NoopLauncher();

  @override
  Future<bool> openPublicHttpsUrl(String url) async => false;
}

/// Root shell aligned with `R7840` / `R8077` (`'TatkalPro'` title).
class TatkalProRecoveryApp extends StatefulWidget {
  const TatkalProRecoveryApp({
    super.key,
    required this.state,
    this.dashboard = false,
    this.agent,
    this.stations = const <StationEntry>[],
    this.trains = const <TrainEntry>[],
    this.launcher = const _NoopLauncher(),
    this.versionProvider,
  });

  final bool dashboard;
  final WidgetBuilder? agent;
  final AppStateController state;
  final List<StationEntry> stations;
  final List<TrainEntry> trains;
  final ExternalLauncher launcher;
  final AppVersionProvider? versionProvider;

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
        builder: (_, _) {
          final mergedTrains = CatalogLoader.mergeTrains(
            widget.trains,
            widget.state.extraTrains,
          );
          return JourneyPlannerScreen(
            bookingMode: widget.state.bookingMode,
            bookingSite: widget.state.bookingSite,
            fromCode: widget.state.fromStation,
            toCode: widget.state.toStation,
            journeyDate: widget.state.journeyDate,
            trainNumber: widget.state.trainNumber,
            travelClass: widget.state.travelClass,
            quota: widget.state.quota,
            scheduleDelay: widget.state.scheduleDelay,
            onModeChanged: widget.state.setBookingMode,
            onSiteChanged: widget.state.setBookingSite,
            onDateChanged: widget.state.setJourneyDate,
            onScheduleDelayChanged: widget.state.setScheduleDelay,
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
                trains: mergedTrains,
                onTrainSelected: (tr) {
                  final match = mergedTrains
                      .where((e) => e.number == tr)
                      .map((e) => e.name)
                      .firstOrNull;
                  widget.state.setTrainSelection(tr, trainName: match);
                },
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
                onFillAndSave: (tr, cls, q) =>
                    widget.state.setTrainSelection(tr, travelCls: cls, q: q),
              ),
            ),
          );
        },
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
          onDelete: widget.state.removePassenger,
        ),
      ),
    );
  }

  void _openBookingsTools(BuildContext navCtx) {
    _open(
      navCtx,
      (routeCtx) => Scaffold(
        appBar: AppBar(title: const Text('My bookings')),
        body: ListView(
          padding: const EdgeInsets.all(12.0),
          children: <Widget>[
            const LocalHistoryTile(),
            const ListTile(
              title: Text('Offline recovery mode'),
              subtitle: Text(
                'Live booking history & railway endpoints are not connected.',
              ),
            ),
            ListTile(
              key: const Key('openPnrLookupTile'),
              leading: const Icon(Icons.confirmation_number_outlined),
              title: const Text('PNR Status'),
              subtitle: const Text('kIg R7807 / R7808 / R7821 / R7832'),
              onTap: () => _open(routeCtx, (_) => const PnrLookupScreen()),
            ),
            ListTile(
              key: const Key('openCancelPnrPreviewTile'),
              leading: const Icon(Icons.cancel_outlined),
              title: const Text('Cancel PNR (preview)'),
              subtitle: const Text('bUg R9499 / R9503 / R9506 (offline only)'),
              onTap: () => _open(
                routeCtx,
                (_) => const CancelPnrScreen(
                  pnr: '0000000000',
                  passengerNames: <String>['Sample Passenger'],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openPayment(BuildContext navCtx) {
    _open(
      navCtx,
      (_) => ListenableBuilder(
        listenable: widget.state,
        builder: (_, _) => PaymentMethodScreen(
          initialProvider: widget.state.paymentProvider,
          initialUpiMode: widget.state.upiMode,
          initialUpiId: widget.state.upiId,
          onSave: ({required provider, required mode, required upiId}) => widget
              .state
              .setPaymentPreferences(provider: provider, mode: mode, id: upiId),
        ),
      ),
    );
  }

  Future<void> _showUpdatePreview(BuildContext navCtx) async {
    var version = '1.0.25+517805';
    final vp = widget.versionProvider;
    if (vp != null) {
      try {
        final info = await vp.getVersion();
        version = '${info.version}+${info.buildNumber}';
      } catch (_) {}
    }
    if (!navCtx.mounted) return;
    await showDialog<void>(
      context: navCtx,
      builder: (_) => UpdateInstallDialog(
        currentVersion: version,
        needsInstallPermission: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TatkalPro',
      debugShowCheckedModeBanner: false,
      theme: widget.dashboard
          ? ThemeData(
              colorSchemeSeed: blue,
              scaffoldBackgroundColor: bg,
              appBarTheme: const AppBarTheme(
                backgroundColor: Colors.white,
                foregroundColor: ink,
              ),
              inputDecorationTheme: InputDecorationTheme(
                filled: true,
                fillColor: pale,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            )
          : null,
      home: Builder(
        builder: (navCtx) => ListenableBuilder(
          listenable: widget.state,
          builder: (_, _) => widget.dashboard
              ? Dashboard(
                  state: widget.state,
                  stations: widget.stations,
                  trains: widget.trains,
                  open: (dest) {
                    switch (dest) {
                      case 'Booking agent':
                        final agent = widget.agent;
                        if (agent != null) {
                          _open(navCtx, agent);
                        } else {
                          ScaffoldMessenger.of(navCtx).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'GeckoView requires the ARM64 preview build.',
                              ),
                            ),
                          );
                        }
                      case 'Planner':
                        _openPlanner(navCtx);
                      case 'Tools':
                        _openBookingsTools(navCtx);
                      case 'Payment settings':
                        _openPayment(navCtx);
                      case 'PNR':
                        _open(navCtx, (_) => const PnrLookupScreen());
                      case 'Updates':
                        _showUpdatePreview(navCtx);
                      case 'Licence':
                        _open(
                          navCtx,
                          (_) => LicenceInfoScreen(
                            launcher: widget.launcher,
                            versionProvider: widget.versionProvider,
                          ),
                        );
                      case 'Help':
                      case 'User guide':
                        _open(
                          navCtx,
                          (_) => HelpGuideScreen(
                            title: dest,
                            launcher: widget.launcher,
                            onCheckUpdate: () => _showUpdatePreview(navCtx),
                          ),
                        );
                    }
                  },
                )
              : HomeScreen(
                  hasIrctcAccount: widget.state.hasIrctcAccount,
                  passengerCount: widget.state.passengers.length,
                  hasPaymentMethod: widget.state.hasPaymentMethod,
                  onDestinationTap: (dest) {
                    switch (dest) {
                      case 'Booking agent':
                        _openPlanner(navCtx);
                      case 'My bookings':
                        _openBookingsTools(navCtx);
                      case 'Passengers':
                        _openPassengers(navCtx);
                      case 'Payment':
                        _openPayment(navCtx);
                      case 'IRCTC account':
                        widget.state.toggleIrctcAccount();
                      case 'Licence':
                        _open(
                          navCtx,
                          (_) => LicenceInfoScreen(
                            launcher: widget.launcher,
                            versionProvider: widget.versionProvider,
                          ),
                        );
                      case 'User guide':
                      case 'Help':
                        _open(
                          navCtx,
                          (_) => HelpGuideScreen(
                            title: dest,
                            launcher: widget.launcher,
                            onCheckUpdate: () => _showUpdatePreview(navCtx),
                          ),
                        );
                    }
                  },
                ),
        ),
      ),
    );
  }
}
