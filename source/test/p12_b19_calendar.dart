import 'dart:convert';
import 'dart:io';

import '../lib/runner_calendar.dart';
import '../lib/fixture_clock.dart';
import 'p12_b18_start.dart' show make, check;

Future<void> main(List<String> args) async {
  final day = DateTime.utc(2028, 3, 1);
  final origin = DateTime.utc(2028, 2, 29, 10).microsecondsSinceEpoch;
  check(
    calendarQuota('OTHER') == null && calendarQuota(' GENERAL ') == null,
    'unsupported',
  );
  check(calendarQuota('lower_berth') == 'GENERAL', 'mobile alias');
  for (final delta in [-120000001, -120000000, 9999999, 10000000]) {
    final now = origin + delta;
    final start = make(FixtureClock());
    final result = fixtureCalendar(
      quota: 'PREMIUM_TATKAL',
      classCode: 'EA',
      journey: day,
      delaySeconds: 10,
      nowMicros: now,
    )!;
    await start.enter(
      from8982: false,
      issue: () => false,
      confirm: () async => true,
      plan: () => result.plan,
      manual: false,
      now: () => now,
    );
    check(
      start.targetMillis ==
          (delta < -120000000
              ? null
              : delta >= 10000000
              ? 0
              : origin ~/ 1000 + 10000),
      'boundary $delta',
    );
    check(start.clock.results.runner.active == (delta >= -120000000), 'active');
  }
  print(
    'PASS calendar to runner, four login/search boundaries and quota controls',
  );
  if (args.isEmpty) return;
  int same = 0, alias = 0, delay = 0, none = 0;
  for (final row in jsonDecode(File(args.single).readAsStringSync())) {
    final q = row[0] as String;
    check(calendarQuota(q) == row[1], 'route');
    final p = fixtureCalendar(
      quota: q,
      classCode: row[2],
      journey: DateTime.parse(row[3]),
      delaySeconds: row[4],
      nowMicros: 0,
    );
    final pc = row[5];
    if (p == null) {
      check(pc == null, 'unplanned');
      none++;
      continue;
    }
    if (pc == null) {
      check(
        ['LOWER BERTH', 'lower berth', 'LOWER_BERTH'].contains(q) &&
            p.label.startsWith('General'),
        'alias',
      );
      alias++;
      continue;
    }
    check(
      p.opening.microsecondsSinceEpoch == pc[0] &&
          p.plan.loginMicros == pc[1] &&
          p.label == pc[3],
      'opening',
    );
    final diff = p.plan.searchMicros! - pc[2];
    check(
      diff ==
          (row[4] == 60
              ? -1000000
              : row[4] == -60
              ? -60000000
              : 0),
      'delay',
    );
    if (diff == 0) {
      same++;
    } else {
      delay++;
    }
  }
  check(same == 468 && alias == 390 && delay == 312 && none == 520, 'counts');
  print(
    'PASS 1690 pairs: $same aligned, $none no fixed time, $alias mobile-only alias, $delay different delays',
  );
}
