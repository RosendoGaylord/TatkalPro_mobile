// Reconstructed executable Flutter representation of `fUg` R8852, R8853,
// R8854, R8855, and R8745.
// P11 update: applies the EXACT binary-recovered `QB@dart:ui` ARGB colors
// extracted from `work/p2/dart/unboxed.tsv` and branch-verified against
// `R8853` (`0x46b75c..0x46bac4`).
import 'package:flutter/material.dart';

import '../domain/recovered_models.dart';

class LiveSeatsSummarySheet extends StatelessWidget {
  const LiveSeatsSummarySheet({
    super.key,
    required this.fromCode,
    required this.toCode,
    required this.trainNumber,
    required this.travelClass,
    required this.quota,
    required this.rawAvailability,
    required this.onFillAndSave,
  });

  final String fromCode;
  final String toCode;
  final String trainNumber;
  final String travelClass;
  final String quota;
  final String rawAvailability;
  final void Function(String train, String travelClass, String quota)
      onFillAndSave;

  static String normalizeSeats(String raw) {
    final upper = raw.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
    if (upper.isEmpty) return '—';
    if (upper.contains('OUTSIDE') && upper.contains('ARP')) return 'Not open yet';
    if (upper.contains('NOTAVAILABLE') ||
        upper.contains('NOT AVL') ||
        upper.contains('REGRET')) {
      return 'REGRET';
    }
    if (upper.contains('DEPARTED')) return 'DEPARTED';
    if (upper.contains('CANCEL')) return 'CANCELLED';
    final avl = RegExp(r'(?:AVAILABLE|AVBL)-?0*(\d+)').firstMatch(upper);
    if (avl != null) return 'AVL ${avl.group(1)}';
    if (upper.contains('AVAILABLE') || upper.contains('AVBL')) return 'AVAILABLE';
    final rac = RegExp(r'RAC0*(\d+)').firstMatch(upper);
    if (rac != null) return 'RAC ${rac.group(1)}';
    final wl = RegExp(r'WL#?/?0*(\d+)').firstMatch(upper);
    if (wl != null) return 'WL ${wl.group(1)}';
    if (upper.contains('WL')) return 'WL';
    return raw.trim();
  }

  /// Matches `R8853` bucket selection (`avl`, `wl`, `no`, `other`).
  static String statusBucket(String normalized) {
    final u = normalized.toUpperCase();
    if (u.startsWith('AVL') || u.startsWith('AVAILABLE') || u.startsWith('RAC')) {
      return 'avl';
    }
    if (u.startsWith('WL')) return 'wl';
    if (u == 'REGRET' || u == 'DEPARTED' || u == 'CANCELLED' || u == 'NOT OPEN YET') {
      return 'no';
    }
    return 'other';
  }

  Widget _tile(String label, String value, {String bucket = 'other'}) {
    final palette = SeatStatusColors.forBucket(bucket);
    return Expanded(
      flex: 1,
      child: Container(
        key: Key('seatTile_$label'),
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: palette.bg,
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: TextStyle(fontSize: 11.0, color: palette.fg),
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15.0,
                fontWeight: FontWeight.bold,
                color: palette.fg,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final seatText = normalizeSeats(rawAvailability);
    final bucket = statusBucket(seatText);
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            '$fromCode → $toCode · $trainNumber',
            style: const TextStyle(fontSize: 15.0, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12.0),
          Row(
            children: <Widget>[
              _tile('Class', travelClass.isEmpty ? '—' : travelClass),
              const SizedBox(width: 8.0),
              _tile('Quota', quota.isEmpty ? '—' : quota),
              const SizedBox(width: 8.0),
              _tile('Seats', seatText, bucket: bucket),
            ],
          ),
          const SizedBox(height: 12.0),
          ElevatedButton(
            key: const Key('useSeatSelectionBtn'),
            onPressed: () {
              // Matches R8854 ordering: pop (R6759) FIRST, then fill & save (R8855).
              Navigator.of(context).pop();
              onFillAndSave(trainNumber, travelClass, quota);
            },
            child: const Text('Use selection'),
          ),
        ],
      ),
    );
  }
}
