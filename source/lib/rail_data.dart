// v1.0.25 data transformations for already decoded local records.
// The record names are aliases. No service client is used here.
import 'local_models.dart' show months;

typedef Input = Map<dynamic, dynamic>;

// R07826. The literal "null" comparison uses the untrimmed string.
String pickValue(Input row, List<String> keys) {
  for (final key in keys) {
    final v = row[key];
    if (v == null) continue;
    final text = v.toString();
    if (text.trim().isNotEmpty && text != 'null') return text.trim();
  }
  return '';
}

class PnrPassenger {
  final int serial;
  final String booked, current, coach, berth, kind;
  PnrPassenger(
    this.serial,
    this.booked,
    this.current,
    this.coach,
    this.berth,
    this.kind,
  );
}

class PnrResult {
  final String pnr,
      trainNumber,
      trainName,
      journeyDate,
      source,
      destination,
      reservedTo,
      boarding,
      travelClass,
      quota,
      chart,
      fare,
      arrival,
      departure,
      distance;
  final bool cancelled;
  final List<PnrPassenger> passengers;
  PnrResult(
    this.pnr,
    this.trainNumber,
    this.trainName,
    this.journeyDate,
    this.source,
    this.destination,
    this.reservedTo,
    this.boarding,
    this.travelClass,
    this.quota,
    this.chart,
    this.fare,
    this.arrival,
    this.departure,
    this.distance,
    this.cancelled,
    this.passengers,
  );
  // R07825
  factory PnrResult.fromMap(Input m) {
    String value(String k) => pickValue(m, [k]);
    String nonzero(String s) => s == '0' ? '' : s;
    final passengers = <PnrPassenger>[];
    final raw = m['passengerList'];
    if (raw is List) {
      for (final row in raw.whereType<Map>()) {
        final current = pickValue(row, [
          'currentStatusDetails',
          'currentStatus',
        ]);
        final coach = pickValue(row, ['currentCoachId', 'bookingCoachId']);
        final berth = pickValue(row, ['currentBerthNo', 'bookingBerthNo']);
        final serial =
            int.tryParse(pickValue(row, ['passengerSerialNumber'])) ??
            passengers.length + 1;
        passengers.add(
          PnrPassenger(
            serial,
            pickValue(row, ['bookingStatusDetails', 'bookingStatus']),
            current,
            nonzero(coach),
            nonzero(berth),
            pickValue(row, ['currentBerthCode', 'bookingBerthCode']),
          ),
        );
      }
    }
    return PnrResult(
      value('pnrNumber'),
      value('trainNumber'),
      value('trainName'),
      value('dateOfJourney'),
      value('sourceStation'),
      value('destinationStation'),
      value('reservationUpto'),
      value('boardingPoint'),
      value('journeyClass'),
      value('quota'),
      value('chartStatus'),
      pickValue(m, ['bookingFare', 'ticketFare']),
      value('arrivalDate'),
      value('departureTime'),
      value('distance'),
      (m['trainCancelStatus'] ?? '').toString().toLowerCase().contains(
        'cancel',
      ),
      passengers,
    );
  }
}

// R07760
int? delayMinutes(Object? raw) {
  final s = (raw ?? '').toString().trim();
  if (s.isEmpty) return null;
  if (s == 'RT' || s.toLowerCase() == 'on time') return 0;
  final m = RegExp(r'^(\d{1,3}):(\d{2})$').firstMatch(s);
  if (m != null) return int.parse(m[1]!) * 60 + int.parse(m[2]!);
  return int.tryParse(s);
}

String _s(Input row, String k) => (row[k] ?? '').toString();

class TrainStop {
  final String code,
      name,
      scheduledArrival,
      scheduledDeparture,
      expectedArrival,
      expectedDeparture,
      platform,
      coachPosition;
  final int? arrivalDelay, departureDelay;
  final double? distance;
  final bool arrived, departed;
  // R07759
  TrainStop.fromMap(Input m)
    : code = _s(m, 'SC').toUpperCase(),
      name = _s(m, 'SN').trim(),
      scheduledArrival = _s(m, 'STA'),
      scheduledDeparture = _s(m, 'STD'),
      expectedArrival = _s(m, 'ETA'),
      expectedDeparture = _s(m, 'ETD'),
      platform = _s(m, 'PF').trim(),
      coachPosition =
          (m['arrivalCoachPosition'] ?? m['departureCoachPosition'] ?? '')
              .toString()
              .trim(),
      arrivalDelay = delayMinutes(m['DARR']),
      departureDelay = delayMinutes(m['DDEP']),
      distance = double.tryParse(_s(m, 'DIST').trim()),
      arrived = m['ISA'] == true,
      departed = m['ISD'] == true;
}

class TrainRun {
  final String number,
      name,
      source,
      sourceName,
      destination,
      destinationName,
      lastStation,
      nextStation,
      event,
      update,
      updateTime,
      coachPosition;
  final int? delay;
  final double? distance;
  final bool arrived;
  final List<TrainStop> stops;
  TrainRun(
    this.number,
    this.name,
    this.source,
    this.sourceName,
    this.destination,
    this.destinationName,
    this.lastStation,
    this.nextStation,
    this.event,
    this.update,
    this.updateTime,
    this.coachPosition,
    this.delay,
    this.distance,
    this.arrived,
    this.stops,
  );
  // R07758
  factory TrainRun.fromMap(Input m) {
    String read(String key) => _s(m, key);
    final stops = (m['STNS'] as List)
        .whereType<Map>()
        .map(TrainStop.fromMap)
        .toList();
    final last = read('LSTN').toUpperCase();
    var coach = '';
    for (final stop in stops) {
      if (stop.coachPosition.isEmpty) continue;
      coach = stop.coachPosition;
      if (stop.code == last) break;
    }
    return TrainRun(
      read('TN'),
      read('TNM'),
      read('SRC'),
      read('SRCN'),
      read('DSTN'),
      read('DSTNN'),
      last,
      read('NPSTN').toUpperCase(),
      read('LEVNT'),
      (m['LUPDFULL'] ?? m['LASTUPD'] ?? '').toString().trim(),
      read('LUPDT').trim(),
      coach,
      int.tryParse(read('LDEL').trim()),
      double.tryParse(read('TTLDIST').trim()),
      m['isArrDSTN'] == true,
      stops,
    );
  }
}

// R07769 and R07770.
String runDate(DateTime d) =>
    "${d.day.toString().padLeft(2, '0')}-${months[d.month - 1]}-${d.year}";

class TrainInstance {
  final String startDate;
  final int status;
  TrainInstance.fromMap(Input m)
    : startDate = _s(m, 'startDate'),
      status = int.tryParse(_s(m, 'trainStatus')) ?? -1;
}

// R07808 and R07821 classify the displayed status string only.
String statusGroup(String current) {
  final s = current.toUpperCase();
  if (s.contains('CAN')) return 'CAN';
  if (s.contains('RAC')) return 'RAC';
  if (s.contains('WL')) return 'WL';
  return 'CNF';
}

bool showsConfirmed(String current) => statusGroup(current) == 'CNF';

// R07812, R07816 and R07811. DateTime preserves the observed overflow
// behavior for numeric month/day values. Keep the input if parsing fails.
DateTime? journeyDate(String text) {
  final named = RegExp(r'(\w{3})\s+(\d{1,2}),\s*(\d{4})').firstMatch(text);
  if (named != null) {
    final month = months.indexWhere(
      (m) => m.toLowerCase() == named[1]!.toLowerCase(),
    );
    if (month >= 0)
      return DateTime(int.parse(named[3]!), month + 1, int.parse(named[2]!));
  }
  final numeric = RegExp(r'(\d{1,2})[-/](\d{1,2})[-/](\d{4})').firstMatch(text);
  if (numeric != null)
    return DateTime(
      int.parse(numeric[3]!),
      int.parse(numeric[2]!),
      int.parse(numeric[1]!),
    );
  return DateTime.tryParse(text);
}

String journeyLabel(String text) {
  final date = journeyDate(text);
  return date == null
      ? text
      : '${date.day} ${months[date.month - 1]} ${date.year}';
}

// Only the time extraction part of R07817. Widget construction remains open.
String timeLabel(String text) {
  final m = RegExp(
    r'(\d{1,2}):(\d{2})(?::\d{2})?\s*([AP]M)?',
    caseSensitive: false,
  ).firstMatch(text);
  if (m == null) return '';
  final marker = m[3];
  return '${m[1]}:${m[2]}${marker == null ? '' : ' ${marker.toUpperCase()}'}';
}
