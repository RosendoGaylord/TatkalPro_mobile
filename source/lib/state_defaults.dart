// P12 B9. Snapshot-specific, offline only. Tagged offsets are not host offsets.
const poolDefaults = <int, String>{
  31: '',
  1798: '3A',
  1802: 'TATKAL',
  1809: 'CREDIT_CARD',
  1831: 'OLD',
  1854: 'IRCTC',
  1840: 'APP',
  1843: 'auto',
};
const defaultPoolSlots = <int, int>{
  31: 1798,
  35: 1802,
  43: 1809,
  71: 1831,
  75: 1854,
  83: 1840,
  87: 1843,
};
String get originalWv => poolDefaults[defaultPoolSlots[0x47]]!;
bool matchesNewSite(String wv) => wv == 'NEW';
List<Object> constructorTrace({required bool lazy}) {
  final writes = <Object>[];
  for (int off = 7; off <= 87; off += 4) {
    writes.add([
      'cfg',
      off,
      4,
      off == 79 ? false : 'PP${defaultPoolSlots[off] ?? 31}',
    ]);
  }
  writes.addAll([
    ['cfg', 91, 8, 10],
    ['cfg', 99, 4, 'list'],
    ['owner', 39, 4, 'cfg'],
    for (final off in [7, 19, 27]) ['owner', off, 8, 0],
    if (lazy) 'lazy',
    ['owner', 15, 4, 'static'],
  ]);
  return writes;
}
