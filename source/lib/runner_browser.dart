// R6870 is an offline projection. Opaque calls never reach a live service.
// statusKind: 0 absent, 1 other, 2 field +7 identical to PP14958.
List<Object> stopProjection(
  int statusKind,
  bool has4f,
  bool flag4b,
  bool flag47,
  bool has0f,
  int mask,
) {
  final out = <Object>[];
  const offsets = [87, 123, 83, 155, 107];
  void check(int i) {
    if (mask & (1 << i) != 0) out.add(['R372', offsets[i]]);
  }

  for (int i = 0; i < 3; i++) {
    check(i);
  }
  if (statusKind == 2 || (has4f && !flag4b && !flag47)) {
    if (!has0f) return out..add('guard');
    out.add(['record', statusKind == 2 ? 'existing' : 'PAYMENT_PENDING']);
    out.add('R16581');
  }
  if (has4f)
    out.addAll([
      'R16594',
      ['write', 79, null],
    ]);
  out.add('R9:6871');
  if (!has0f) return out..add('guard');
  out.addAll(['R3586', 'R588']);
  check(3);
  check(4);
  out.addAll([
    ['write', 147, '0'],
    ['opaque', 14983],
    ['opaque', 14984],
  ]);
  return out;
}

// Inject only local doubles or an offline test session. Await completion in the
// test harness. The original R6871 does not await frameMode before slot writes.
abstract interface class BrowserControls {
  Future<void> frameMode(String mode);
  Future<void> reload();
  Future<void> goBack();
}

Future<void>? runnerControl(
  int region,
  BrowserControls? browser,
  Map<int, Object?> slots,
) {
  switch (region) {
    case 6875:
      return browser?.reload();
    case 6878:
      return browser?.goBack();
    case 6871:
      final counter = slots[0x33] as int;
      final result = browser?.frameMode('');
      slots[0x1f] = false;
      for (final offset in [0x23, 0x27, 0x9f, 0xbf]) {
        slots[offset] = '';
      }
      slots[0xb3] = null;
      slots[0x43] = false;
      slots[0x33] = counter + 1;
      slots[0x6f] = null;
      slots[0x5f] = -1;
      return result;
    default:
      throw UnsupportedError('R$region');
  }
}
