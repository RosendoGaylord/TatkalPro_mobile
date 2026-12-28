// Offline observations only. The Future and stop boundary are supplied by tests.
// R6869 -> R16800. The null target is a guard, not a declined request.
Future<List<String>> exitTrace(
  bool present,
  Future<Object?> Function() request,
  void Function() stop,
) async {
  if (!present) return ['guard'];
  final events = ['closure6872', 'request', 'await'];
  final answer = await request();
  if (identical(answer, true)) {
    events.add('stop');
    stop();
  }
  return events..add('return');
}

// R372 clears +7 even on a rejected class. Smi dispatch uses class 61.
// The indirect comparison result for a heap value is supplied externally.
class CleanupTrace {
  Object? slot7;
  CleanupTrace(this.slot7);
  List<String> run({
    required bool cold,
    required int cid,
    required bool Function() compareZero,
    required bool Function() call342,
  }) {
    slot7 = null;
    if (cid != 61 && cid != 62) return [];
    final log = [if (cold) 'init', 'compare0'];
    final result = compareZero();
    log.add('342');
    call342();
    if (result) log.add('334');
    return log;
  }
}

// R16319 observations through entry to R14440 only.
List<String> transportTrace(bool disposed, String method, int sid, bool extra) {
  if (disposed && method != 'dispose') return ['eqDispose', 'return'];
  return [
    if (disposed) 'eqDispose',
    'map',
    if (sid < -1073741824 || sid > 1073741823) 'box',
    'sid',
    if (extra) 'extra',
    'channel',
  ];
}
