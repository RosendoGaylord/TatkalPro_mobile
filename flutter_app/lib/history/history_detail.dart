import 'local_history.dart';

// A read-only projection. Do not retain the original account, passenger or PNR fields.
class HistoryDetail {
  final String train, route, travelDate, travelClass, status;
  final int passengerCount;
  final String? refund;
  HistoryDetail(HistoryEntry entry)
    : train = entry.train,
      route = '${entry.from} → ${entry.to}',
      travelDate = entry.travelDate,
      travelClass = entry.travelClass,
      status = entry.status,
      passengerCount = entry.passengers.length,
      refund = entry.status == 'TICKET_CANCELLED' && entry.refund.isNotEmpty
          ? entry.refund
          : null;
}
