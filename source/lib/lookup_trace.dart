// Offline projection of an observed path, not a substitute for a Flutter provider.
List<Object> lookupTrace({
  required bool direct,
  required bool cached,
  required bool present,
  required bool staticBit,
  required bool missingOwner,
}) {
  final trace = <Object>[
    if (!direct) 6774,
    6775,
    'lookup',
    if (direct) 'R20',
    6776,
  ];
  if (missingOwner) return trace..add('guard');
  trace.add(['flag', false]);
  if (!cached) {
    trace.addAll([3538, 3538, 6777, if (present) 'dispatch', 'cache']);
  }
  trace.addAll([
    ['flag', true],
    3538,
    if (!staticBit && !present) 'nullCheck',
    present ? 'value' : 'null',
  ]);
  return trace;
}
