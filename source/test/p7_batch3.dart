import '../lib/seats_widgets.dart';

/// Offline verification for P7 Batch 3 Live Seats widget structures
/// (`R8852`, `R8853`, `R8854`, `R8855`, `R8745`).
void main() {
  var checks = 0;
  void expect(bool cond, String label) {
    if (!cond) throw StateError('FAIL: $label');
    checks++;
  }

  // R8745 availability normalization
  final cases = <List<Object>>[
    ['', '—', SeatsStatusKind.other],
    ['Outside ARP period', 'Not open yet', SeatsStatusKind.other],
    ['NOTAVAILABLE', 'REGRET', SeatsStatusKind.no],
    ['NOT AVL', 'REGRET', SeatsStatusKind.no],
    ['TRAIN CANCELLED', 'CANCELLED', SeatsStatusKind.no],
    ['AVAILABLE-0042', 'AVL 42', SeatsStatusKind.avl],
    ['AVBL007', 'AVL 7', SeatsStatusKind.avl],
    ['AVAILABLE', 'AVAILABLE', SeatsStatusKind.avl],
    ['RAC0015', 'RAC 15', SeatsStatusKind.wl],
    ['GNWL#12', 'WL 12', SeatsStatusKind.wl],
    ['RLWL/003', 'WL 3', SeatsStatusKind.wl],
    ['WL', 'WL', SeatsStatusKind.wl],
    ['DEPARTED', 'DEPARTED', SeatsStatusKind.no],
  ];
  for (final c in cases) {
    final norm = normalizeAvailabilityLabel(c[0] as String);
    expect(norm.label == c[1], 'R8745 label for ${c[0]} -> ${norm.label}');
    expect(norm.kind == c[2], 'R8745 kind for ${c[0]} -> ${norm.kind}');
  }

  // R8853 geometry & color pool IDs
  expect(SeatsStatusTileSpec.cornerRadius == 12.0, 'R8853 cornerRadius=12.0');
  expect(SeatsStatusTileSpec.valueFontSize == 15.0, 'R8853 valueFontSize=15.0');
  expect(SeatsStatusTileSpec.expandedFlex == 1, 'R8853 expandedFlex=1');
  final avlColors = SeatsTileColorRefs.forKind(SeatsStatusKind.avl);
  final wlColors = SeatsTileColorRefs.forKind(SeatsStatusKind.wl);
  final noColors = SeatsTileColorRefs.forKind(SeatsStatusKind.no);
  final otherColors = SeatsTileColorRefs.forKind(SeatsStatusKind.other);
  expect(avlColors.backgroundPoolId == 11288 && avlColors.foregroundPoolId == 11301, 'R8853 avl color refs');
  expect(wlColors.backgroundPoolId == 11290 && wlColors.foregroundPoolId == 11302, 'R8853 wl color refs');
  expect(noColors.backgroundPoolId == 11291 && noColors.foregroundPoolId == 11303, 'R8853 no color refs');
  expect(otherColors.backgroundPoolId == 6630 && otherColors.foregroundPoolId == 6622, 'R8853 other color refs');

  // R8852 summary sheet + 3 R8853 tile calls + fallback dash
  final sheet = SeatsSummarySheetSpec(
    fromCode: 'NDLS',
    toCode: 'BCT',
    trainNumber: '12952',
    travelClass: '3A',
    quota: '',
    rawAvailability: 'AVAILABLE-0024',
  );
  expect(sheet.routeHeader == 'NDLS → BCT', 'R8852 route header');
  final tiles = sheet.buildTiles();
  expect(tiles.length == 3, 'R8852 invokes R8853 three times');
  expect(tiles[0].label == 'Class' && tiles[0].value == '3A', 'R8852 tile 1 Class');
  expect(tiles[1].label == 'Quota' && tiles[1].value == '—', 'R8852 tile 2 Quota fallback dash');
  expect(tiles[2].label == 'Seats' && tiles[2].value == 'AVL 24' && tiles[2].kind == SeatsStatusKind.avl, 'R8852 tile 3 Seats');

  // R8854 closure ordering: pop (R6759) THEN fillAndSave (R8855)
  final order = <String>[];
  final toast = sheet.triggerUseSelection(
    popRoute: () => order.add('pop'),
    fillAndSavePlanner: (tr, cls, q) => order.add('save:$tr:$cls:$q'),
  );
  expect(order.length == 2 && order[0] == 'pop' && order[1] == 'save:12952:3A:', 'R8854 pops before calling R8855');
  expect(toast.endsWith(' filled in the Journey Planner and saved'), 'R8855 toast suffix');

  print('PASS $checks P7 Batch 3 Live Seats widget checks');
}
