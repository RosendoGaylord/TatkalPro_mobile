// Snapshot-local PP identities. Never classify user-facing text as an enum.
const recordLabels = <int, String>{
  14958: 'payment',
  14893: 'need',
  14997: 'error',
  14996: 'invalid',
  15304: 'blocked',
  15268: 'session',
};
const phaseLabels = <int, String>{
  1114: 'active',
  1425: 'defunct',
  1424: 'initial',
  1402: 'failed',
  1406: 'inactive',
};
int stopKind(int? pp) => pp == null
    ? 0
    : pp == 14958
    ? 2
    : 1;
List<Object> markTrace(int phase, bool alreadyMarked, bool hasOwner) {
  if (phase != 1114 || alreadyMarked) return [];
  return [
    [51, true],
    if (hasOwner) 1412 else 'guard',
  ];
}

List<Object> cleanupTrace(int? heapCid, bool r349, bool lazy) {
  final selected = heapCid == null || heapCid == 61 || heapCid == 62;
  return [
    [7, null],
    if (selected) ...[if (lazy) 'init', 349, 342, if (r349) 334],
  ];
}

class DisposeTrace {
  bool disposed = false;
  List<Object> run(int sid, bool fallback, bool lazy) {
    if (disposed) return [];
    disposed = true;
    return [
      [27, true],
      if (!fallback) ...[
        if (lazy) 'init',
        ['remove', sid.toString(), sid < -1073741824 || sid > 1073741823],
        'dispose',
      ],
    ];
  }
}
