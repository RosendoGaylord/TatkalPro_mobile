// Offline P12 candidate. Model adapted from source/lib/local_models.dart at 6216c08.
// R6246, R6247 and R6242. Read-only. Diagnostic states are new.
import 'dart:convert';

typedef Row = Map<String, dynamic>;
String _text(Row m, String key, [String fallback = '']) =>
    (m[key] ?? fallback) as String;
Row _row(dynamic value) => Row.from(value as Map);
List<Row> _rows(dynamic values) => ((values as List?) ?? []).map(_row).toList();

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

enum HistoryState { empty, ready, malformed, unavailable }

class LocalHistory {
  static const key = 'booking_history_v1';
  final HistoryState state;
  final List<HistoryEntry> rows;
  const LocalHistory._(this.state, [this.rows = const []]);
  static Future<LocalHistory> read(
    Future<String?> Function(String) reader,
  ) async {
    String? raw;
    try {
      raw = await reader(key);
    } catch (_) {
      return const LocalHistory._(HistoryState.unavailable);
    }
    if (raw == null || raw.isEmpty)
      return const LocalHistory._(HistoryState.empty);
    try {
      final entries = _rows(jsonDecode(raw) as List)
          .map(HistoryEntry.fromMap)
          .toList(growable: false);
      return LocalHistory._(
        entries.isEmpty ? HistoryState.empty : HistoryState.ready,
        List.unmodifiable(entries),
      );
    } on FormatException {
      return const LocalHistory._(HistoryState.malformed);
    } on TypeError {
      return const LocalHistory._(HistoryState.malformed);
    }
  }
}
