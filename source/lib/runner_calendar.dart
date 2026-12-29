// Offline, ASCII fixtures only. R6310 dynamic upper/replace/contains are
// modeled with desktop corroboration. R6311 supplies the internal quota.
import 'runner_start.dart';

String? calendarQuota(String raw) {
  final q = raw.toUpperCase().replaceAll('_', ' ');
  if (q.contains('TATKAL')) return 'TATKAL';
  if (q == 'GENERAL' || q == 'LOWER BERTH') return 'GENERAL';
  return null;
}

// A null result means no modeled calendar. Caller retains manual control.
({DateTime opening, StartPlan plan, String label})? fixtureCalendar({
  required String quota,
  required String classCode,
  required DateTime journey,
  required int delaySeconds,
  required int nowMicros,
}) {
  final route = calendarQuota(quota);
  if (route == null) return null;
  final opening = fixtureOpening(journey, route, classCode);
  final result = planAtOpening(
    openingMicros: opening.microsecondsSinceEpoch,
    nowMicros: nowMicros,
    delaySeconds: delaySeconds,
    classCode: classCode,
    tatkal: route == 'TATKAL',
  );
  return (opening: opening, plan: result.plan, label: result.label);
}
