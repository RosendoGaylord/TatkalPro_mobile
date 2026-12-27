// Tagged receiver offsets only. The caller owns the receiver.
void applyRunnerReset(int id, Map<int, Object?> receiver) {
  if (id != 6928 && id != 6941) throw UnsupportedError('R$id');
  receiver[0x33] = (receiver[0x33] as int) + 1;
  receiver[0x23] = '';
  receiver[0x9f] = '';
  if (id == 6941) receiver[0x27] = '';
  receiver[0x2b] = false;
  receiver[0x2f] = false;
  receiver[0xa3] = false;
  if (id == 6941) receiver[0x43] = false;
  receiver[0x5f] = 0;
}

const runnerTargets = <int, int>{
  6869: 16800,
  6925: 16835,
  6930: 6931,
  6935: 16836,
  6936: 16837,
  6938: 6939,
  6943: 6944,
  6949: 6950,
  8981: 8982,
  8983: 8984,
};
T forwardCaptured<C, T>(int region, C context, T Function(int, C) invoke) {
  final target = runnerTargets[region];
  if (target == null) throw UnsupportedError('R$region');
  return invoke(target, context);
}
