// Reconstructed from v1.0.25. Region IDs refer to the preserved ARM64 image.
// Model names are descriptive aliases. See evidence/p2_routines.tsv.
import 'dart:convert';

import 'recovered.dart' show BrowserPreference;

typedef Row = Map<String, dynamic>;
String _text(Row m, String key, [String fallback = '']) =>
    (m[key] ?? fallback) as String;
Row _row(dynamic value) => Row.from(value as Map);
List<Row> _rows(dynamic values) => ((values as List?) ?? []).map(_row).toList();

// CID 303, R08773, R06255, R06256.
class SavedPassenger {
  final String name, gender, berth, catering;
  final int age;
  SavedPassenger.fromMap(Row m)
    : name = _text(m, 'name'),
      age = (m['age'] ?? 25) as int,
      gender = _text(m, 'gender', 'M'),
      berth = _text(m, 'berth', 'LB'),
      catering = _text(m, 'catering', 'Veg');
  Row summary() => {'name': name, 'age': age};
  Row toMap() => {
    'name': name,
    'age': age,
    'gender': gender,
    'berth': berth,
    'catering': catering,
  };
}

// CID 301, R06246, R06247, R06242. Passenger rows keep their additional keys.
class HistoryEntry {
  final String timestamp,
      date,
      status,
      failureReason,
      pnr,
      train,
      from,
      to,
      travelDate,
      travelClass,
      quota,
      user,
      site,
      refund;
  final List<Row> passengers;
  HistoryEntry.fromMap(Row m)
    : timestamp = _text(m, 'timestamp'),
      date = _text(m, 'date'),
      status = _text(m, 'status', 'FAILED'),
      failureReason = _text(m, 'failure_reason'),
      pnr = _text(m, 'pnr'),
      train = _text(m, 'train'),
      from = _text(m, 'from'),
      to = _text(m, 'to'),
      travelDate = _text(m, 'travel_date'),
      travelClass = _text(m, 'class'),
      quota = _text(m, 'quota'),
      passengers = _rows(m['passengers']),
      user = _text(m, 'user'),
      site = _text(m, 'site'),
      refund = _text(m, 'refund');
  Row toMap() => {
    'timestamp': timestamp,
    'date': date,
    'status': status,
    'failure_reason': failureReason,
    'pnr': pnr,
    'train': train,
    'from': from,
    'to': to,
    'travel_date': travelDate,
    'class': travelClass,
    'quota': quota,
    'passengers': passengers,
    'user': user,
    'site': site,
    'refund': refund,
  };
}

// CID 281, R09212, R09213, R06294.
class SeatStatus {
  final String status, fare, state;
  final List<Row> details;
  SeatStatus.fromMap(Row m)
    : status = _text(m, 'st'),
      fare = _text(m, 'f'),
      state = _text(m, 's', 'wait'),
      details = _rows(m['d']);
  Row toMap() => {'st': status, 'f': fare, 's': state, 'd': details};
}

// CID 280, R09210, R09211, R06292, R06293.
class BoardTrain {
  final String number, name, departure, arrival, duration, days;
  final List<String> classes;
  final Map<String, SeatStatus> availability;
  BoardTrain.fromMap(Row m)
    : number = _text(m, 'no'),
      name = _text(m, 'n'),
      departure = _text(m, 'dp'),
      arrival = _text(m, 'ar'),
      duration = _text(m, 'du'),
      days = _text(m, 'dy'),
      classes = List<String>.from((m['c'] ?? []) as Iterable),
      availability = ((m['x'] as Map?) ?? {}).map(
        (key, value) =>
            MapEntry(key as String, SeatStatus.fromMap(_row(value))),
      );
  Row toMap() => {
    'no': number,
    'n': name,
    'dp': departure,
    'ar': arrival,
    'du': duration,
    'dy': days,
    'c': classes,
    'x': availability.map((key, value) => MapEntry(key, value.toMap())),
  };
}

// CID 279, R09208, R09209, R06290, R06291. The time can be absent.
class SeatBoard {
  final String from, to, date, quota;
  final DateTime? updated;
  final List<BoardTrain> trains;
  SeatBoard.fromMap(Row m)
    : from = _text(m, 'f'),
      to = _text(m, 't'),
      date = _text(m, 'd'),
      quota = _text(m, 'q', 'TATKAL'),
      updated = m['u'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(m['u'] as int),
      trains = ((m['tr'] as List?) ?? [])
          .map((v) => BoardTrain.fromMap(_row(v)))
          .toList();
  Row toMap() => {
    'f': from,
    't': to,
    'd': date,
    'q': quota,
    'u': updated?.millisecondsSinceEpoch,
    'tr': trains.map((t) => t.toMap()).toList(),
  };
  String get key => [from, to, date, quota].join('|');
}

// R06313.
String durationLabel(Duration value) {
  final days = value.inDays, hours = value.inHours, minutes = value.inMinutes;
  if (days >= 1) {
    final extra = hours % 24;
    return '$days day${days == 1 ? '' : 's'}${extra > 0 ? ' $extra h' : ''}';
  }
  if (hours >= 1) {
    final extra = minutes % 60;
    return '$hours h${extra > 0 ? ' $extra min' : ''}';
  }
  return '${minutes < 1 ? 1 : minutes} min';
}

// Local test seam. These calls are never connected to a phone's preferences.
abstract interface class LocalValues {
  Object? read(String key);
  Future<bool> write(String key, Object value);
  Future<bool> remove(String key);
}

typedef OpenValues = Future<LocalValues> Function();

class SavedData {
  final OpenValues open;
  SavedData(this.open);
  // Local history operations only. No request is made to a booking service.
  // R16581, R17337 with R08506.
  Future<void> appendHistory(HistoryEntry entry) async {
    final entries = await history();
    entries.add(entry);
    await saveHistory(entries);
  }

  Future<void> removeTimestamp(String timestamp) async {
    final entries = await history();
    entries.removeWhere((e) => e.timestamp == timestamp);
    await saveHistory(entries);
  }

  HistoryEntry _minimal(
    DateTime date,
    String pnr,
    String site,
    String status,
    String refund,
  ) {
    final entry = makeHistory(
      now: date,
      status: status,
      pnr: pnr,
      train: '',
      from: '',
      to: '',
      travelDate: '',
      travelClass: '',
      quota: '',
      passengers: [],
      user: '',
      site: site,
    );
    return HistoryEntry.fromMap({...entry.toMap(), 'refund': refund});
  }

  // R17341, predicate R08511.
  Future<void> recordSuccess(
    String pnr,
    String site,
    DateTime Function() clock,
  ) async {
    final entries = await history();
    if (entries.any((e) => e.pnr == pnr)) return;
    entries.add(_minimal(clock(), pnr, site, 'SUCCESS', ''));
    await saveHistory(entries);
  }

  // R17587. Update all matching rows. Keep the original timestamp and site.
  Future<void> recordCancellation(
    String pnr,
    String refund,
    String site,
    DateTime Function() clock,
  ) async {
    final entries = await history();
    var found = false;
    for (var i = 0; i < entries.length; i++) {
      if (entries[i].pnr != pnr) continue;
      entries[i] = HistoryEntry.fromMap({
        ...entries[i].toMap(),
        'status': 'TICKET_CANCELLED',
        'refund': refund,
      });
      found = true;
    }
    if (!found)
      entries.add(_minimal(clock(), pnr, site, 'TICKET_CANCELLED', refund));
    await saveHistory(entries);
  }

  // R16590, R06245. A malformed row invalidates the batch.
  Future<List<HistoryEntry>> history() async {
    final raw = (await open()).read('booking_history_v1') as String?;
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((v) => HistoryEntry.fromMap(_row(v)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // R16582, R06241, R17339.
  Future<void> saveHistory(List<HistoryEntry> entries) async {
    final prefs = await open();
    await prefs.write(
      'booking_history_v1',
      jsonEncode(entries.map((e) => e.toMap()).toList()),
    );
  }

  Future<void> clearHistory() async {
    await (await open()).remove('booking_history_v1');
  }

  // R17071, R17072, R07768. Only duplicates of the new value are removed.
  Future<List<String>> recents(String key) async {
    try {
      return (await open()).read(key) as List<String>? ?? const [];
    } catch (_) {
      return const [];
    }
  }

  Future<void> remember(String key, String value) async {
    try {
      final prefs = await open();
      final old = prefs.read(key) as List<String>? ?? const [];
      await prefs.write(
        key,
        [value, ...old.where((e) => e != value)].take(6).toList(),
      );
    } catch (_) {
      return;
    }
  }

  // R17512, R17501. The clock is an injected local time for repeatability.
  Future<(String, String)> balance() async {
    final p = await open();
    return (
      p.read('ewallet_balance') as String? ?? '',
      p.read('ewallet_balance_at') as String? ?? '',
    );
  }

  Future<void> saveBalance(String text, DateTime Function() clock) async {
    final p = await open();
    final now = clock();
    String two(int i) => i.toString().padLeft(2, '0');
    await p.write('ewallet_balance', text);
    await p.write(
      'ewallet_balance_at',
      '${two(now.day)}/${two(now.month)} ${two(now.hour)}:${two(now.minute)}',
    );
  }

  // R18492. Preserve the previous in-memory value on a failed read.
  Future<void> loadBrowser(BrowserPreference browser) async {
    try {
      browser.gecko =
          ((await open()).read('browser_engine') as String? ?? 'gecko') !=
          'webview';
    } catch (_) {
      return;
    }
  }
}

// R08776, R16602, R06295, R06289, R17533, R17490. This offline model
// separates the original cache-reset branch from any real device storage.
class BoardCache {
  final OpenValues open;
  final boards = <String, SeatBoard>{};
  String? current;
  String seatClass = 'ALL';
  bool _loaded = false;
  BoardCache(this.open);

  void select(SeatBoard? board) {
    if (board == null) {
      if (current != null) boards.remove(current);
      return;
    }
    current = board.key;
    boards[current!] = board;
  }

  Future<void> setSeatClass(String value) async {
    seatClass = value;
    final p = await open();
    await p.write('seat_class', value);
  }

  Future<void> save() async {
    try {
      final p = await open();
      if (boards.length > 8) {
        final keys = boards.keys.toList();
        DateTime stamp(String k) => boards[k]!.updated ?? DateTime(2000);
        keys.sort((a, b) => stamp(a).compareTo(stamp(b)));
        for (final k in keys.take(boards.length - 8)) {
          if (k != current) boards.remove(k);
        }
      }
      final data = {
        'c': current,
        'b': boards.map((k, v) => MapEntry(k, v.toMap())),
      };
      await p.write('seat_boards_v2', jsonEncode(data));
      await p.remove('seat_board_v1');
    } catch (_) {
      return;
    }
  }

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final p = await open();
      final v2 = p.read('seat_boards_v2') as String?;
      if (v2 != null) {
        final data = jsonDecode(v2) as Row;
        final rows = data['b'] as Map? ?? {};
        for (final entry in rows.entries) {
          boards[entry.key as String] = SeatBoard.fromMap(_row(entry.value));
        }
        current = data['c'] as String?;
        if (current != null && !boards.containsKey(current)) current = null;
      } else {
        final v1 = p.read('seat_board_v1') as String?;
        if (v1 != null) select(SeatBoard.fromMap(jsonDecode(v1) as Row));
      }
      seatClass = p.read('seat_class') as String? ?? 'ALL';
      // R09207 + R09206. Only applies to the explicitly supplied test store.
      if ((p.read('seat_fix') as int?) != 1) {
        boards.clear();
        select(null);
        current = null;
        await p.remove('seat_boards_v2');
        await p.remove('seat_board_v1');
        await p.write('seat_fix', 1);
      }
    } catch (_) {
      return;
    }
  }
}

// R06248. The input fields are grouped here for readability. The clock is
// supplied by the caller. The original record reads local time once.
HistoryEntry makeHistory({
  required DateTime now,
  required String status,
  required String pnr,
  String failureReason = '',
  required String train,
  required String from,
  required String to,
  required String travelDate,
  required String travelClass,
  required String quota,
  required List<SavedPassenger> passengers,
  required String user,
  required String site,
}) {
  String two(int i) => i.toString().padLeft(2, '0');
  final date = '${now.year}-${two(now.month)}-${two(now.day)}';
  return HistoryEntry.fromMap({
    'timestamp': '$date ${two(now.hour)}:${two(now.minute)}:${two(now.second)}',
    'date': date,
    'status': status,
    'failure_reason': pnr.isEmpty ? failureReason : '',
    'pnr': pnr,
    'train': train,
    'from': from,
    'to': to,
    'travel_date': travelDate,
    'class': travelClass,
    'quota': quota,
    'passengers': passengers.map((v) => v.summary()).toList(),
    'user': user,
    'site': site,
    'refund': '',
  });
}

// R06307 and R06308.
const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
String shortDate(DateTime d) =>
    '${weekdays[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
String shortTime(DateTime d) {
  final h = d.hour % 12;
  return '${h == 0 ? 12 : h}:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
}

// R06310–R06312. Calendar calculation only, using the APK's own rules.
// These values describe this release and do not constitute live timetable data.
const acClasses = {'1A', '2A', '3A', '3E', 'CC', 'EC', 'EA', 'EV', 'VC'};
String quotaCategory(String quota) {
  final q = quota.toUpperCase().replaceAll('_', ' ');
  if (q.contains('TATKAL')) return 'tatkal';
  if (q == 'GENERAL' || q == 'LOWER BERTH') return 'general';
  return 'other';
}

DateTime? openingForQuota(String quota, String travelClass, DateTime date) {
  final c = quotaCategory(quota);
  if (c == 'other') return null;
  return calendarOpening(
    date,
    c == 'tatkal' ? 'TATKAL' : 'GENERAL',
    travelClass,
  );
}

DateTime calendarOpening(DateTime date, String quota, String travelClass) {
  final special = quota == 'TATKAL' || quota == 'PREMIUM_TATKAL';
  final d = DateTime(
    date.year,
    date.month,
    date.day,
  ).subtract(Duration(days: special ? 1 : 60));
  return DateTime(
    d.year,
    d.month,
    d.day,
    special ? (acClasses.contains(travelClass) ? 10 : 11) : 8,
  );
}
