import 'local_history.dart';

class HistoryStats {
  final int total, successful, thisMonth;
  const HistoryStats._(this.total, this.successful, this.thisMonth);
  int get failed => total - successful;
  double get rawPercent => total == 0 ? 0.0 : successful / total * 100;
  // UI approximation pending identification of the external rounding helper.
  int get displayPercent => rawPercent.round();
  static bool qualifies(String status) =>
      status == 'SUCCESS' || status == 'TICKET_CANCELLED';
  factory HistoryStats.fromRows(Iterable<HistoryEntry> rows, DateTime now) {
    final prefix = "${now.year}-${now.month.toString().padLeft(2, '0')}";
    int count = 0, success = 0, month = 0;
    for (final row in rows) {
      count++;
      if (qualifies(row.status)) success++;
      if (row.date.startsWith(prefix)) month++;
    }
    return HistoryStats._(count, success, month);
  }
}
