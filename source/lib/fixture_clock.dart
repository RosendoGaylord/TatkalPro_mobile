import 'runner_clock.dart';

// Virtual time only. Equal-time ordering is a lab choice.
class FixtureClock {
  int now = 0;
  final queue = <({int at, int interval, Future<void> Function() fire})>[];
  Cancel add(Duration delay, bool repeat, Future<void> Function() fire) {
    if (delay.inMilliseconds <= 0) throw ArgumentError.value(delay);
    queue.add((
      at: now + delay.inMilliseconds,
      interval: repeat ? delay.inMilliseconds : 0,
      fire: fire,
    ));
    return () => queue.removeWhere((e) => identical(e.fire, fire));
  }

  Future<void> advance(int ms) async {
    if (ms < 0) throw ArgumentError.value(ms);
    final until = now + ms;
    while (queue.isNotEmpty) {
      queue.sort((a, b) => a.at.compareTo(b.at));
      if (queue.first.at > until) break;
      final task = queue.removeAt(0);
      now = task.at;
      if (task.interval > 0)
        queue.add((
          at: now + task.interval,
          interval: task.interval,
          fire: task.fire,
        ));
      await task.fire();
    }
    now = until;
  }
}
