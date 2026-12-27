/// P7 Batch 3 reconstruction of the Live Seats summary sheet, status tile,
/// tap-to-planner closure, and availability normalizer from library `fUg`
/// (`_mya@706296674`, cid 2846).
///
/// Verified ARM64 regions in libapp.so:
/// - R8852 (0x46ac8c..0x46b75c, 2768 B, func_id=3005): summary/sheet builder
/// - R8853 (0x46b75c..0x46bad0,  884 B): status tile builder (3 calls from R8852)
/// - R8854 (0x46bad0..0x46bb54,  132 B, func_id=3006, PP[11333]): pop + R8855 closure
/// - R8855 (0x46bb54..0x46bdbc,  616 B): fills Journey Planner & saves
/// - R8745 (0x464140..0x4646a8, 1384 B): seat availability status normalizer
///
/// Color ARGB literals of `QB@dart:ui` constants are referenced by verified pool
/// ID (`PP[...]`) rather than invented hex values. Original obfuscated names are
/// mapped to descriptive aliases.

library;

/// Matches `R8853` named parameter `Btb` (`PP[11349]`).
enum SeatsStatusKind { avl, wl, no, other }

/// Maps `SeatsStatusKind` to the exact `PP[id]` keys used by `R8853` for
/// background (`0x46b7ec..0x46b840`) and foreground (`0x46b8fc..0x46b950`) colors.
class SeatsTileColorRefs {
  const SeatsTileColorRefs(this.backgroundPoolId, this.foregroundPoolId);

  final int backgroundPoolId;
  final int foregroundPoolId;

  static SeatsTileColorRefs forKind(SeatsStatusKind kind) {
    switch (kind) {
      case SeatsStatusKind.avl:
        return const SeatsTileColorRefs(11288, 11301);
      case SeatsStatusKind.wl:
        return const SeatsTileColorRefs(11290, 11302);
      case SeatsStatusKind.no:
        return const SeatsTileColorRefs(11291, 11303);
      case SeatsStatusKind.other:
        return const SeatsTileColorRefs(6630, 6622);
    }
  }
}

/// Normalized availability text and tone corresponding to `R8745` string rules.
class NormalizedAvailability {
  const NormalizedAvailability(this.label, this.kind);

  final String label;
  final SeatsStatusKind kind;
}

/// Partial reconstruction of `R8745` (`0x464140..0x4646a8`) using the exact
/// regex patterns and string literals verified from `pool_refs.tsv`.
NormalizedAvailability normalizeAvailabilityLabel(String raw) {
  final upper = raw.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
  if (upper.isEmpty) {
    return const NormalizedAvailability('—', SeatsStatusKind.other);
  }
  if (upper.contains('OUTSIDE') && upper.contains('ARP')) {
    return const NormalizedAvailability('Not open yet', SeatsStatusKind.other);
  }
  if (upper.contains('NOTAVAILABLE') || upper.contains('NOT AVL')) {
    return const NormalizedAvailability('REGRET', SeatsStatusKind.no);
  }
  if (upper.contains('REGRET')) {
    return const NormalizedAvailability('REGRET', SeatsStatusKind.no);
  }
  if (upper.contains('DEPARTED')) {
    return const NormalizedAvailability('DEPARTED', SeatsStatusKind.no);
  }
  if (upper.contains('CANCEL')) {
    return const NormalizedAvailability('CANCELLED', SeatsStatusKind.no);
  }
  final avlMatch = RegExp(r'(?:AVAILABLE|AVBL)-?0*(\d+)').firstMatch(upper);
  if (avlMatch != null) {
    return NormalizedAvailability('AVL ${avlMatch.group(1)}', SeatsStatusKind.avl);
  }
  if (upper.contains('AVAILABLE') || upper.contains('AVBL')) {
    return const NormalizedAvailability('AVAILABLE', SeatsStatusKind.avl);
  }
  final racMatch = RegExp(r'RAC0*(\d+)').firstMatch(upper);
  if (racMatch != null) {
    return NormalizedAvailability('RAC ${racMatch.group(1)}', SeatsStatusKind.wl);
  }
  final wlEndMatch = RegExp(r'WL#?/?0*(\d+)$').firstMatch(upper);
  if (wlEndMatch != null) {
    return NormalizedAvailability('WL ${wlEndMatch.group(1)}', SeatsStatusKind.wl);
  }
  final wlMatch = RegExp(r'WL#?/?0*(\d+)').firstMatch(upper);
  if (wlMatch != null) {
    return NormalizedAvailability('WL ${wlMatch.group(1)}', SeatsStatusKind.wl);
  }
  if (upper.contains('WL')) {
    return const NormalizedAvailability('WL', SeatsStatusKind.wl);
  }
  return NormalizedAvailability(raw.trim(), SeatsStatusKind.other);
}

/// Widget descriptor matching `R8853` (`0x46b75c..0x46bad0`):
/// `Expanded(flex: 1, child: Container(decoration: BoxDecoration(color, radius: 12), child: Column([label, value])))`.
class SeatsStatusTileSpec {
  const SeatsStatusTileSpec({
    required this.label,
    required this.value,
    this.kind = SeatsStatusKind.other,
  });

  /// `fmov d0, #12.0` at `0x46b854` -> `Radius.circular(12.0)` on all 4 corners.
  static const double cornerRadius = 12.0;

  /// `PP[11351]` = `0x1.ep+3` = `15.0`.
  static const double valueFontSize = 15.0;

  /// `0x46baa0`: `Expanded(flex: 1)` wrapping the tile container.
  static const int expandedFlex = 1;

  final String label;
  final String value;
  final SeatsStatusKind kind;

  SeatsTileColorRefs get colorRefs => SeatsTileColorRefs.forKind(kind);
}

/// Structured model for `R8852` (`0x46ac8c..0x46b75c`) and its `R8854` -> `R8855`
/// action callback.
class SeatsSummarySheetSpec {
  SeatsSummarySheetSpec({
    required this.fromCode,
    required this.toCode,
    required this.trainNumber,
    required this.travelClass,
    required this.quota,
    required this.rawAvailability,
  }) : normalizedAvailability = normalizeAvailabilityLabel(rawAvailability);

  static const String routeArrow = ' → ';
  static const String dotSeparator = ' · ';
  static const String fallbackDash = '—';
  static const String plannerSavedSuffix =
      ' filled in the Journey Planner and saved';

  final String fromCode;
  final String toCode;
  final String trainNumber;
  final String travelClass;
  final String quota;
  final String rawAvailability;
  final NormalizedAvailability normalizedAvailability;

  String get routeHeader => '$fromCode$routeArrow$toCode';

  /// Matches the 3 `R8853` calls inside `R8852` (`0x46ae64`, `0x46aebc`, `0x46af4c`).
  List<SeatsStatusTileSpec> buildTiles() => <SeatsStatusTileSpec>[
        SeatsStatusTileSpec(
          label: 'Class',
          value: travelClass.isEmpty ? fallbackDash : travelClass,
        ),
        SeatsStatusTileSpec(
          label: 'Quota',
          value: quota.isEmpty ? fallbackDash : quota,
        ),
        SeatsStatusTileSpec(
          label: 'Seats',
          value: normalizedAvailability.label,
          kind: normalizedAvailability.kind,
        ),
      ];

  /// Models `R8854` (`0x46bad0..0x46bb54`): pops the sheet via `popRoute` (`R6759`)
  /// first, then calls `fillAndSavePlanner` (`R8855`) with the selected tuple.
  String triggerUseSelection({
    required void Function() popRoute,
    required void Function(String train, String travelClass, String quota)
        fillAndSavePlanner,
  }) {
    popRoute();
    fillAndSavePlanner(trainNumber, travelClass, quota);
    return '$trainNumber$dotSeparator$travelClass$dotSeparator$quota$plannerSavedSuffix';
  }
}
