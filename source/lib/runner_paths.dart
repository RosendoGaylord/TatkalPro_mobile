// Offline event projections only. No script, storage, dispatch or live service.
// PP ids are opaque. Negative labels denote modeled results of R6788/R6800.
List<List<Object?>> runnerPath(
  int entry, {
  required bool matchesNew,
  required bool has0f,
  required bool has6f,
  required bool flag1f,
}) {
  final out = <List<Object?>>[];
  void maybeClear() {
    if (has0f && has6f) out.add(['callback', 15051]);
  }

  switch (entry) {
    case 6924:
      out.add(['write', 115, true]);
      break;
    case 6927:
      out.add(['write', 111, null]);
      break;
    case 6926:
      maybeClear();
      break;
    case 6932:
    case 6933:
      if (flag1f) out.add([16792, entry == 6933 ? 14939 : 14746]);
      break;
    case 6938:
      out.addAll([
        ['callback', 15063],
        [16792, 15064],
      ]);
      break;
    case 6930:
    case 6943:
      maybeClear();
      if (!has0f) {
        out.add(['null_guard']);
        break;
      }
      out.addAll([
        ['call', 6775],
        ['write', 71, false],
      ]);
      if (entry == 6943) {
        out.addAll([
          [6278, 15072],
          [16792, matchesNew ? 14939 : 14746],
        ]);
      } else {
        out.addAll([
          [6278, 15052],
          [16792, 15053],
          [16792, 15054],
        ]);
        if (!matchesNew) out.add(['write', 35, 14728]);
        out.add([16792, matchesNew ? -6788 : -6800]);
        out.add(['defer', matchesNew ? 15055 : 15056, 14727, 742]);
      }
      break;
    default:
      throw UnsupportedError('Unmapped entry $entry');
  }
  return out;
}
