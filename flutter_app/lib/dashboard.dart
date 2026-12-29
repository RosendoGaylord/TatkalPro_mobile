import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/catalog_loader.dart';
import 'history/local_history.dart' hide Row;
import 'history/history_stats.dart';
import 'history/history_detail.dart';
import 'history/history_detail_page.dart';
import 'screens/passenger_form_screen.dart';
import 'screens/passengers_screen.dart';
import 'screens/station_picker_screen.dart';
import 'screens/train_search_screen.dart';
import 'state/app_state.dart';

const blue = Color(0xff1d55cc),
    ink = Color(0xff152138),
    grey = Color(0xff606b7a),
    bg = Color(0xfff2f5fb),
    pale = Color(0xfff7f8fc),
    gold = Color(0xffffbc00),
    green = Color(0xff209d54);
const grad = LinearGradient(
  colors: [Color(0xff0c1d3c), Color(0xff123066), blue],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);
const gap = SizedBox(height: 12), space = SizedBox(width: 9);
const classes = ['3A', '2A', '1A', 'SL', 'CC', 'EC', '3E', '2S'];
const quotas = {
  'TATKAL': 'Tatkal',
  'GENERAL': 'General',
  'LADIES': 'Ladies',
  'PREMIUM TATKAL': 'Prem Tatkal',
  'LOWER BERTH': 'Lower Berth/Sr. Citizen',
};
const services = [
  'Booking agent',
  'My bookings',
  'Passengers',
  'Payment',
  'IRCTC account',
  'Licence',
  'User guide',
  'Help',
];
const symbols = [
  Icons.smart_toy_outlined,
  Icons.confirmation_number_outlined,
  Icons.groups_outlined,
  Icons.account_balance_wallet_outlined,
  Icons.badge_outlined,
  Icons.workspace_premium_outlined,
  Icons.menu_book,
  Icons.support_agent,
];
const colors = [
  blue,
  Colors.deepPurple,
  Colors.cyan,
  green,
  Colors.deepOrange,
  Colors.amber,
  blue,
  Colors.pink,
];
Widget label(
  String s, [
  double size = 14,
  Color color = ink,
  FontWeight weight = FontWeight.w700,
]) => Text(
  s,
  style: TextStyle(color: color, fontSize: size, fontWeight: weight),
);
Widget hint(String s) => label(s, 12, grey, FontWeight.w400);
Widget panel(
  List<Widget> items, {
  Color color = Colors.white,
  double pad = 14,
}) => Container(
  width: double.infinity,
  padding: EdgeInsets.all(pad),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(15),
    border: Border.all(color: const Color(0xffdfe2e8)),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: items,
  ),
);
Widget tap(Widget child, VoidCallback run) =>
    InkWell(onTap: run, borderRadius: BorderRadius.circular(12), child: child);
Widget button(String name, VoidCallback run, {bool yellow = false}) =>
    FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 49),
        backgroundColor: yellow ? gold : blue,
        foregroundColor: yellow ? ink : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: run,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (yellow) ...[const Icon(Icons.rocket_launch), space],
          Flexible(
            child: Text(
              name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
Widget tile(
  IconData icon,
  String title,
  String sub,
  VoidCallback action, {
  Color color = blue,
}) => Material(
  type: MaterialType.transparency,
  child: ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 10),
    leading: Icon(icon, color: color),
    title: label(title),
    subtitle: sub.isEmpty ? null : hint(sub),
    trailing: const Icon(Icons.chevron_right, color: grey),
    onTap: action,
  ),
);
Widget choice(String text, bool selected, VoidCallback onTap) => ChoiceChip(
  showCheckmark: false,
  selected: selected,
  selectedColor: blue,
  backgroundColor: Colors.white,
  side: BorderSide(color: selected ? blue : const Color(0xffdde0e6)),
  shape: const StadiumBorder(),
  label: label(text, 12, selected ? Colors.white : ink),
  onSelected: (_) => onTap(),
);

class Dashboard extends StatefulWidget {
  const Dashboard({
    super.key,
    required this.state,
    required this.stations,
    required this.trains,
    required this.open,
  });
  final AppStateController state;
  final List<StationEntry> stations;
  final List<TrainEntry> trains;
  final ValueChanged<String> open;
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  AppStateController get s => widget.state;
  int tab = 0;
  String filter = 'All classes';
  Future<LocalHistory>? history;
  void refresh() {
    history = LocalHistory.read((k) async {
      final p = await SharedPreferences.getInstance();
      await p.reload();
      return p.getString(k);
    });
  }

  void select(int i) => setState(() {
    tab = i;
    if (i == 2) refresh();
  });
  void go(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  void note(String msg) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
  void open(String dest) {
    switch (dest) {
      case 'My bookings':
        select(2);
      case 'Passengers':
        go(
          ListenableBuilder(
            listenable: s,
            builder: (_, _) => PassengersScreen(
              passengers: s.passengers,
              onAdd: () => passenger(),
              onEdit: (i, _) => passenger(i),
              onDelete: s.removePassenger,
            ),
          ),
        );
      case 'Payment':
        sheet(_Payment(s, () => widget.open('Payment settings')));
      case 'IRCTC account':
        go(_Account(s));
      default:
        widget.open(dest);
    }
  }

  void sheet(Widget content) => showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: bg,
    clipBehavior: Clip.antiAlias,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: FractionallySizedBox(heightFactor: .88, child: content),
    ),
  );
  void passenger([int? i]) {
    if (i == null && s.passengers.length >= 6) {
      note('Maximum 6 passengers allowed');
      return;
    }
    sheet(
      PassengerFormScreen(
        isEditing: i != null,
        initialPassenger: i == null ? null : s.passengers[i],
        onSaved: (p) {
          if (i == null) {
            s.addPassenger(p);
          } else {
            s.updatePassenger(i, p);
          }
        },
      ),
    );
  }

  void station(bool from) => go(
    StationPickerScreen(
      fieldKey: from ? 'fromField' : 'toField',
      stations: widget.stations,
      onSelected: (st) =>
          from ? s.setFromStation(st.code) : s.setToStation(st.code),
    ),
  );
  String name(String code) =>
      widget.stations.where((e) => e.code == code).firstOrNull?.name ??
      'Select station';
  List<TrainEntry> get trains =>
      CatalogLoader.mergeTrains(widget.trains, s.extraTrains);
  void train() {
    final list = trains;
    go(
      TrainSearchScreen(
        initialQuery: s.trainNumber,
        trains: list,
        onTrainSelected: (n) => s.setTrainSelection(
          n,
          trainName: list.where((e) => e.number == n).firstOrNull?.name,
        ),
      ),
    );
  }

  String get date {
    final d = DateTime.tryParse(s.journeyDate);
    return d == null
        ? 'Select date'
        : MaterialLocalizations.of(context).formatMediumDate(d);
  }

  Future<void> pick() async {
    final now = DateUtils.dateOnly(DateTime.now()),
        last = DateTime.now().add(const Duration(days: 120));
    final d = DateTime.tryParse(s.journeyDate) ?? now;
    final day = await showDatePicker(
      context: context,
      initialDate: d.isBefore(now) || d.isAfter(last) ? now : d,
      firstDate: now,
      lastDate: last,
    );
    if (day != null && mounted)
      s.setJourneyDate(day.toIso8601String().split('T').first);
  }

  Widget route(bool live) {
    Widget stop(bool from) {
      final c = from ? s.fromStation : s.toStation;
      return Expanded(
        child: tap(
          Column(
            crossAxisAlignment: from
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.end,
            children: [
              label(from ? 'From' : 'To', 12, live ? Colors.white70 : grey),
              label(c.isEmpty ? '—' : c, 22, live ? Colors.white : ink),
              if (!live) hint(name(c)),
            ],
          ),
          () => station(from),
        ),
      );
    }

    return Row(
      children: [
        stop(true),
        IconButton.filledTonal(
          onPressed: s.swapStations,
          style: IconButton.styleFrom(
            backgroundColor: live ? Colors.transparent : Colors.white,
            foregroundColor: live ? Colors.white : blue,
          ),
          icon: const Icon(Icons.swap_horiz),
        ),
        stop(false),
      ],
    );
  }

  Widget half(
    IconData icon,
    String title,
    String value,
    VoidCallback run, [
    String? sub,
  ]) => Expanded(
    child: tap(
      panel(
        [
          Row(
            children: [
              Icon(icon, color: blue, size: 18),
              space,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    hint(title),
                    label(value, 13),
                    if (sub != null) hint(sub),
                  ],
                ),
              ),
            ],
          ),
        ],
        color: pale,
        pad: 9,
      ),
      run,
    ),
  );
  Widget segment(
    List<String> items,
    int active,
    ValueChanged<int> change, {
    bool live = false,
  }) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: live ? Colors.white12 : pale,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        for (final (i, t) in items.indexed)
          Expanded(
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: i == active
                    ? (live ? Colors.white : blue)
                    : Colors.transparent,
                foregroundColor: i == active
                    ? (live ? blue : Colors.white)
                    : (live ? Colors.white : ink),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              onPressed: () => change(i),
              child: Text(
                t,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
      ],
    ),
  );
  Widget home() {
    final h = DateTime.now().hour;
    final ready =
        s.hasIrctcAccount && s.passengers.isNotEmpty && s.hasPaymentMethod;
    final pay = s.hasPaymentMethod
        ? '${s.paymentProvider} · ${s.upiMode == 'QR'
              ? 'QR'
              : s.upiMode == 'APP'
              ? 'Pay in UPI app'
              : 'UPI ID'}'
        : 'Choose payment';
    return SingleChildScrollView(
      key: const PageStorageKey('planner'),
      child: Stack(
        children: [
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 205,
            child: DecoratedBox(decoration: BoxDecoration(gradient: grad)),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 17, 14, 42),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: label('⚡ TatkalPro', 21, Colors.white)),
                      tap(
                        label('Offline preview', 12, Colors.white),
                        () => open('Licence'),
                      ),
                    ],
                  ),
                  gap,
                  label(
                    'Good ${h < 12
                        ? "morning"
                        : h < 17
                        ? "afternoon"
                        : "evening"} 👋',
                    14,
                    Colors.white,
                  ),
                  label(
                    'Plan your Tatkal journey',
                    12,
                    Colors.white70,
                    FontWeight.normal,
                  ),
                  const SizedBox(height: 22),
                  panel([
                    tap(
                      Row(
                        children: [
                          const Icon(
                            Icons.route_outlined,
                            color: blue,
                            size: 20,
                          ),
                          space,
                          label('Journey Planner', 16),
                        ],
                      ),
                      () => open('Planner'),
                    ),
                    gap,
                    panel([route(false)], color: pale),
                    gap,
                    Row(
                      children: [
                        half(Icons.calendar_month, 'Journey date', date, pick),
                        space,
                        half(
                          Icons.train,
                          'Train',
                          s.trainNumber.isEmpty
                              ? 'Select train'
                              : s.trainNumber,
                          train,
                          trains
                              .where((t) => t.number == s.trainNumber)
                              .firstOrNull
                              ?.name,
                        ),
                      ],
                    ),
                    gap,
                    label('Class', 12, grey),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 7,
                        children: [
                          for (final c in classes)
                            choice(
                              c,
                              s.travelClass == c,
                              () => s.setTrainSelection(
                                s.trainNumber,
                                travelCls: c,
                              ),
                            ),
                        ],
                      ),
                    ),
                    label('Quota', 12, grey),
                    Wrap(
                      spacing: 7,
                      children: [
                        for (final q in quotas.entries)
                          choice(
                            q.value,
                            s.quota == q.key,
                            () => s.setTrainSelection(s.trainNumber, q: q.key),
                          ),
                      ],
                    ),
                    gap,
                    label('Book on', 12, grey),
                    segment(
                      ['IRCTC\nOld site', 'IRCTC\nNew site'],
                      s.bookingSite == 'IRCTC OLD' ? 0 : 1,
                      (i) =>
                          s.setBookingSite(i == 0 ? 'IRCTC OLD' : 'IRCTC NEW'),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => note(
                          'RailOne is unavailable in this offline build.',
                        ),
                        child: const Text('RailOne · Beta · app agent'),
                      ),
                    ),
                    panel([
                      Row(
                        children: [
                          Expanded(
                            child: label(
                              'Passengers · ${s.passengers.length} of 6',
                              13,
                            ),
                          ),
                          TextButton(
                            onPressed: () => passenger(),
                            child: const Text('+ Add'),
                          ),
                        ],
                      ),
                      for (final (i, p) in s.passengers.indexed)
                        tile(
                          Icons.person,
                          p.fullName,
                          '${p.age} · ${p.gender} · ${p.berth} · ${p.catering}',
                          () => passenger(i),
                        ),
                    ], pad: 6),
                    gap,
                    panel([
                      tile(
                        Icons.phone_android,
                        'Payment',
                        pay,
                        () => open('Payment'),
                      ),
                    ], pad: 0),
                    gap,
                    label('Start mode', 12, grey),
                    segment(
                      ['⏱ Automatic', '☝ Manual'],
                      s.bookingMode == 'auto' ? 0 : 1,
                      (i) => s.setBookingMode(i == 0 ? 'auto' : 'manual'),
                    ),
                    if (s.bookingMode == 'auto') ...[
                      gap,
                      label('Search time relative to opening', 12, grey),
                      DropdownButton<int>(
                        isExpanded: true,
                        value: s.scheduleDelay,
                        items: [
                          for (int i = -60; i <= 59; i++)
                            DropdownMenuItem(
                              value: i,
                              child: Text(
                                i == 0
                                    ? 'Exactly at opening'
                                    : '${i.abs()} seconds ${i < 0 ? "before" : "after"} opening',
                              ),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) s.setScheduleDelay(v);
                        },
                      ),
                      hint('Timing is saved. No live search is scheduled.'),
                    ],
                    gap,
                    button(
                      'Start now',
                      () => open('Booking agent'),
                      yellow: true,
                    ),
                  ]),
                  gap,
                  panel([
                    Row(
                      children: [
                        Expanded(child: label('Before you book')),
                        label(
                          ready ? 'Ready' : 'Incomplete',
                          12,
                          ready ? green : grey,
                        ),
                      ],
                    ),
                    for (final (title, ok, sub) in [
                      (
                        'IRCTC account',
                        s.hasIrctcAccount,
                        s.hasIrctcAccount ? 'Saved' : 'Add your IRCTC login',
                      ),
                      (
                        'Passengers',
                        s.passengers.isNotEmpty,
                        '${s.passengers.length} passenger(s)',
                      ),
                      ('Payment', s.hasPaymentMethod, pay),
                    ])
                      tile(
                        ok ? Icons.check_circle : Icons.radio_button_unchecked,
                        title,
                        sub,
                        () => open(title),
                        color: ok ? green : grey,
                      ),
                  ]),
                  gap,
                  Row(
                    children: [
                      for (final (i, title, sub) in [
                        (0, 'Live Status', 'Where is my train'),
                        (1, 'PNR Status', 'Ticket & berth'),
                      ])
                        Expanded(
                          child: tap(
                            Container(
                              margin: EdgeInsets.only(
                                left: i * 4.0,
                                right: (1 - i) * 4.0,
                              ),
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: LinearGradient(
                                  colors: i == 0
                                      ? [blue, Colors.lightBlue]
                                      : [Colors.deepPurple, Colors.pink],
                                ),
                              ),
                              child: Column(
                                children: [
                                  label(title, 14, Colors.white),
                                  label(sub, 11, Colors.white70),
                                ],
                              ),
                            ),
                            () => i == 0
                                ? note(
                                    'Live train status requires a connection.',
                                  )
                                : open('PNR'),
                          ),
                        ),
                    ],
                  ),
                  gap,
                  panel([
                    label('Services'),
                    gap,
                    LayoutBuilder(
                      builder: (_, c) {
                        final count = c.maxWidth < 300 ? 3 : 4;
                        return Wrap(
                          runSpacing: 22,
                          children: [
                            for (final (i, title) in services.indexed)
                              SizedBox(
                                width: c.maxWidth / count,
                                child: tap(
                                  Column(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: colors[i].withAlpha(25),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Icon(
                                          symbols[i],
                                          color: colors[i],
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        title,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  () => open(title),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    gap,
                  ]),
                  gap,
                  const Text(
                    'Independent booking assistant. Not affiliated with IRCTC or Indian Railways. Offline preview only.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: grey, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget live() => ListView(
    padding: EdgeInsets.zero,
    children: [
      Container(
        decoration: const BoxDecoration(gradient: grad),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                label('LIVE SEATS', 13, Colors.white70),
                gap,
                route(true),
                gap,
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white12,
                    alignment: Alignment.centerLeft,
                  ),
                  onPressed: pick,
                  icon: const Icon(Icons.calendar_month),
                  label: Text(date),
                ),
                segment(
                  ['Tatkal', 'General'],
                  s.quota == 'GENERAL'
                      ? 1
                      : s.quota == 'TATKAL'
                      ? 0
                      : -1,
                  (i) => s.setTrainSelection(
                    s.trainNumber,
                    q: i == 0 ? 'TATKAL' : 'GENERAL',
                  ),
                  live: true,
                ),
              ],
            ),
          ),
        ),
      ),
      panel([
        Row(
          children: [
            Expanded(child: label('No board yet')),
            FilledButton.icon(
              onPressed: () =>
                  note('Offline preview · live availability is not connected.'),
              icon: const Icon(Icons.refresh),
              label: const Text('Search'),
            ),
          ],
        ),
        DropdownButton<String>(
          value: filter,
          items: [
            for (final c in ['All classes', ...classes])
              DropdownMenuItem(value: c, child: Text(c)),
          ],
          onChanged: (v) => setState(() {
            filter = v ?? filter;
          }),
        ),
      ]),
      const SizedBox(height: 55),
      const Icon(Icons.bar_chart_rounded, size: 50, color: blue),
      gap,
      const Text(
        'See every train and its seats in one place',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      gap,
      Center(child: hint('Choose From, To, date and Tatkal or General.')),
    ],
  );
  Widget bookings() => SafeArea(
    child: Column(
      children: [
        ListTile(
          title: label('My Bookings', 17),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => open('Tools'),
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => select(2),
              ),
              IconButton(
                icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
                onPressed: () => note('History is read-only in this build.'),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<LocalHistory>(
            future: history,
            builder: (_, snap) {
              if (snap.connectionState != ConnectionState.done)
                return const Center(child: CircularProgressIndicator());
              final data = snap.data;
              if (data == null ||
                  data.state == HistoryState.malformed ||
                  data.state == HistoryState.unavailable)
                return Center(
                  child: TextButton(
                    onPressed: () => select(2),
                    child: const Text('Unable to read history · Retry'),
                  ),
                );
              final stats = HistoryStats.fromRows(data.rows, DateTime.now());
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (title, n, color) in [
                          ('Total', '${stats.total}', ink),
                          ('Successful', '${stats.successful}', green),
                          ('Failed', '${stats.failed}', grey),
                          (
                            'Success Rate',
                            '${stats.displayPercent}%',
                            Colors.redAccent,
                          ),
                          ('This Month', '${stats.thisMonth}', Colors.orange),
                        ])
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                label(title, 10, grey, FontWeight.normal),
                                label(n, 17, color),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: data.rows.isEmpty
                        ? const Center(
                            child: Text(
                              'No bookings yet.\nBooking history appears here after running the agent.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: grey),
                            ),
                          )
                        : ListView(
                            children: [
                              for (final r in data.rows)
                                Card(
                                  child: tile(
                                    Icons.confirmation_number_outlined,
                                    r.status,
                                    '${r.train} · ${r.from} → ${r.to} · ${r.travelDate}',
                                    () => go(
                                      HistoryDetailPage(
                                        detail: HistoryDetail(r),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
  Widget more(bool you) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.all(14),
      children: [
        label(you ? 'You' : 'Menu', 18),
        const SizedBox(height: 24),
        if (you) ...[
          panel([
            tile(
              Icons.account_circle,
              'IRCTC account',
              s.hasIrctcAccount ? 'Saved' : 'Add account',
              () => open('IRCTC account'),
            ),
          ]),
          gap,
          tap(
            Container(
              decoration: BoxDecoration(
                gradient: grad,
                borderRadius: BorderRadius.circular(15),
              ),
              padding: const EdgeInsets.all(20),
              child: label('🏅  Licence  ›', 16, Colors.white),
            ),
            () => open('Licence'),
          ),
          gap,
          panel([
            tile(
              Icons.badge_outlined,
              'IRCTC account & website',
              s.bookingSite,
              () => open('IRCTC account'),
            ),
            const Divider(),
            tile(
              Icons.account_balance_wallet_outlined,
              'IRCTC eWallet · Add money',
              'Payment preferences',
              () => open('Payment'),
            ),
            const Divider(),
            tile(
              Icons.public,
              'Browser mode',
              'GeckoView · Offline',
              () => open('Booking agent'),
            ),
          ], pad: 5),
        ] else ...[
          panel([
            tile(
              Icons.workspace_premium_outlined,
              'Licence',
              'Free bookings, buy, activate',
              () => open('Licence'),
              color: Colors.amber,
            ),
            const Divider(),
            tile(
              Icons.system_update,
              'Check for updates',
              'Installed version',
              () => open('Updates'),
            ),
          ], pad: 5),
          gap,
          panel([
            tile(
              Icons.location_on_outlined,
              'Live train status',
              'Where is my train — delay, platform, route',
              () => note('Unavailable offline'),
              color: Colors.cyan,
            ),
            const Divider(),
            tile(
              Icons.confirmation_number_outlined,
              'PNR status',
              'Booking, current status, coach & berth',
              () => open('PNR'),
              color: Colors.deepPurple,
            ),
          ], pad: 5),
          gap,
          panel([
            tile(
              Icons.menu_book,
              'User guide',
              '13 languages',
              () => open('User guide'),
            ),
            const Divider(),
            tile(
              Icons.chat_outlined,
              'Help on WhatsApp',
              'Support options',
              () => open('Help'),
              color: green,
            ),
            const Divider(),
            tile(
              Icons.email_outlined,
              'Email support',
              'Support options',
              () => open('Help'),
              color: Colors.pink,
            ),
            const Divider(),
            tile(
              Icons.public,
              'Website',
              'Support options',
              () => open('Help'),
              color: Colors.cyan,
            ),
          ], pad: 5),
          gap,
          panel([
            label('⚡ TatkalPro for Android'),
            gap,
            hint('Offline recovery preview · No live bookings or payments'),
            TextButton(
              onPressed: () => open('Planner'),
              child: const Text('Journey tools'),
            ),
            TextButton(
              onPressed: () => open('Tools'),
              child: const Text('Booking tools'),
            ),
          ]),
        ],
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: tab == 0,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) select(0);
    },
    child: Scaffold(
      backgroundColor: bg,
      body: switch (tab) {
        0 => home(),
        1 => live(),
        2 => bookings(),
        3 => more(true),
        _ => more(false),
      },
      bottomNavigationBar: NavigationBar(
        height: 76,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xffe6edfc),
        selectedIndex: tab,
        onDestinationSelected: select,
        destinations: [
          for (final (i, t, icon) in [
            (0, 'Home', Icons.home),
            (1, 'Live Seats', Icons.bar_chart_rounded),
            (2, 'My Bookings', Icons.confirmation_number),
            (3, 'You', Icons.person),
            (4, 'Menu', Icons.menu),
          ])
            NavigationDestination(
              icon: Icon(icon, color: i == tab ? blue : grey),
              label: t,
            ),
        ],
      ),
    ),
  );
}

class _Account extends StatefulWidget {
  const _Account(this.s);
  final AppStateController s;
  @override
  State<_Account> createState() => _AccountState();
}

class _AccountState extends State<_Account> {
  late final user = TextEditingController(text: widget.s.accountName);
  late final pass = TextEditingController();
  late String site = widget.s.bookingSite;
  bool hidden = true;
  @override
  void dispose() {
    user.dispose();
    pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Scaffold(
      appBar: AppBar(title: label('IRCTC account & journey', 17)),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          label('IRCTC Website', 12, blue),
          gap,
          panel([
            for (final (v, t) in [
              ('IRCTC OLD', 'IRCTC Old Website'),
              ('IRCTC NEW', 'IRCTC New Website (Beta)'),
            ])
              tile(
                site == v
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                t,
                '',
                () => setState(() {
                  site = v;
                }),
              ),
            hint('Offline preview. Use test details only.'),
          ]),
          gap,
          label('IRCTC Account', 12, blue),
          gap,
          panel([
            TextField(
              controller: user,
              decoration: const InputDecoration(labelText: 'Username'),
            ),
            gap,
            TextField(
              controller: pass,
              obscureText: hidden,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: 'Password',
                helperText: 'Leave blank to keep existing password',
                suffixIcon: IconButton(
                  onPressed: () => setState(() {
                    hidden = !hidden;
                  }),
                  icon: const Icon(Icons.visibility_outlined),
                ),
              ),
            ),
          ]),
          gap,
          label('Journey', 12, blue),
          gap,
          panel([
            label('${s.fromStation} → ${s.toStation}'),
            gap,
            hint(
              '${s.journeyDate} · ${s.trainNumber} · ${s.travelClass} · ${s.quota}',
            ),
            hint('Edit journey in the Home planner.'),
          ]),
          gap,
          button('Save Details', () async {
            if (!s.saveAccount(user.text, pass.text, site)) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Check username and password or storage access.',
                  ),
                ),
              );
              return;
            }
            await s.flush();
            if (!context.mounted) return;
            if (s.lastPersistenceError != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Could not save securely.')),
              );
              return;
            }
            Navigator.pop(context);
          }),
        ],
      ),
    );
  }
}

class _Payment extends StatefulWidget {
  const _Payment(this.s, this.advanced);
  final AppStateController s;
  final VoidCallback advanced;
  @override
  State<_Payment> createState() => _PaymentState();
}

class _PaymentState extends State<_Payment> {
  late String provider = widget.s.paymentProvider;
  late String mode = widget.s.upiMode;
  late bool wallet = widget.s.walletFlag;
  @override
  Widget build(BuildContext context) {
    final upi = provider == 'PHONEPE' || provider == 'GOOGLEPAY';
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: label('Payment', 17),
        actions: [CloseButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          label('Pay with', 12, blue),
          gap,
          panel([
            for (final (code, t) in [
              ('EWALLET', '⚡ IRCTC eWallet'),
              ('UPI', '🔁 BHIM / UPI'),
              ('CREDIT_CARD', '💳 Credit Card'),
              ('DEBIT_CARD', '🏧 Debit Card'),
              ('NET_BANKING', '🏦 Net Banking'),
              ('TOPUP', '👛 eWallet top-up'),
            ]) ...[
              Builder(
                builder: (_) {
                  final selected = code == 'UPI'
                      ? upi
                      : code == 'TOPUP'
                      ? provider.startsWith('EWALLET_')
                      : provider == code;
                  return Container(
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xffedf3ff) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? blue : Colors.black12,
                      ),
                    ),
                    child: tile(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      t,
                      selected && upi
                          ? 'PhonePe or Google Pay — by QR or your UPI app.'
                          : '',
                      () => setState(() {
                        provider = code == 'UPI'
                            ? (upi ? provider : 'PHONEPE')
                            : code == 'TOPUP'
                            ? 'EWALLET_UPI'
                            : code;
                      }),
                    ),
                  );
                },
              ),
              gap,
            ],
          ]),
          if (upi) ...[
            gap,
            label('BHIM / UPI', 12, blue),
            gap,
            panel([
              hint('Payment gateway'),
              Wrap(
                spacing: 8,
                children: [
                  for (final (code, t) in [
                    ('PHONEPE', 'PhonePe'),
                    ('GOOGLEPAY', 'Google Pay'),
                  ])
                    choice(
                      t,
                      provider == code,
                      () => setState(() {
                        provider = code;
                      }),
                    ),
                ],
              ),
              gap,
              hint('How to pay'),
              for (final (v, t) in [
                ('APP', 'Pay using UPI app'),
                ('QR', 'Pay using QR'),
              ])
                tile(
                  mode == v
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  t,
                  '',
                  () => setState(() {
                    mode = v;
                  }),
                ),
            ]),
          ],
          gap,
          SwitchListTile(
            title: label('Use IRCTC eWallet balance first'),
            value: wallet,
            onChanged: (v) => setState(() {
              wallet = v;
            }),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              widget.advanced();
            },
            child: const Text('More payment settings'),
          ),
          hint('Preferences only. No payment will be made.'),
          gap,
          button('Save Payment', () {
            if (widget.s.writesBlocked) return;
            widget.s.setPaymentPreferences(
              provider: provider,
              mode: mode,
              wallet: wallet,
            );
            Navigator.pop(context);
          }),
        ],
      ),
    );
  }
}
