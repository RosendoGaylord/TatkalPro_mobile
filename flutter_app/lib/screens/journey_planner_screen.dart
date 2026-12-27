// Reconstructed executable Flutter representation of `dUg` R8565 & R8572.
// Preserves observed booking modes ('manual'/'auto'), sites ('IRCTC OLD'/
// 'IRCTC NEW'/'RailOne'), station field keys ('fromField'/'toField'), and
// layout constants (13.0, 11.0, 24.0, 12.0).
// P11 update: adds journey date (`dd`), active train/class/quota summary, and
// schedule delay (`sd`, clamped -60..59) control.
import 'package:flutter/material.dart';

class JourneyPlannerScreen extends StatelessWidget {
  const JourneyPlannerScreen({
    super.key,
    required this.bookingMode,
    required this.bookingSite,
    required this.fromCode,
    required this.toCode,
    this.journeyDate = '',
    this.trainNumber = '',
    this.travelClass = '3A',
    this.quota = 'TQ',
    this.scheduleDelay = 10,
    required this.onModeChanged,
    required this.onSiteChanged,
    this.onDateChanged,
    this.onScheduleDelayChanged,
    required this.onPickFrom,
    required this.onPickTo,
    required this.onOpenTrainSearch,
    required this.onOpenSeatsSummary,
  });

  final String bookingMode;
  final String bookingSite;
  final String fromCode;
  final String toCode;
  final String journeyDate;
  final String trainNumber;
  final String travelClass;
  final String quota;
  final int scheduleDelay;
  final ValueChanged<String> onModeChanged;
  final ValueChanged<String> onSiteChanged;
  final ValueChanged<String>? onDateChanged;
  final ValueChanged<int>? onScheduleDelayChanged;
  final VoidCallback onPickFrom;
  final VoidCallback onPickTo;
  final VoidCallback onOpenTrainSearch;
  final VoidCallback onOpenSeatsSummary;

  void _selectSite(BuildContext context, String site) {
    if (site == 'RailOne') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Booking through RailOne is coming soon. Use IRCTC Old or New site for now.',
          ),
        ),
      );
      return;
    }
    onSiteChanged(site);
  }

  Future<void> _pickDate(BuildContext context) async {
    final cb = onDateChanged;
    if (cb == null) return;
    final now = DateTime.now();
    final initial = DateTime.tryParse(journeyDate) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 120)),
    );
    if (picked == null) return;
    final iso =
        '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    cb(iso);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Booking agent')),
      body: ListView(
        padding: const EdgeInsets.all(12.0),
        children: <Widget>[
          const Text('Mode', style: TextStyle(fontSize: 13.0)),
          const SizedBox(height: 12.0),
          Wrap(
            spacing: 12.0,
            children: <Widget>[
              ChoiceChip(
                label: const Text('manual'),
                selected: bookingMode == 'manual',
                onSelected: (_) => onModeChanged('manual'),
              ),
              ChoiceChip(
                label: const Text('auto'),
                selected: bookingMode == 'auto',
                onSelected: (_) => onModeChanged('auto'),
              ),
            ],
          ),
          const SizedBox(height: 24.0),
          const Text('Site', style: TextStyle(fontSize: 13.0)),
          const SizedBox(height: 12.0),
          Wrap(
            spacing: 12.0,
            children: <String>['IRCTC OLD', 'IRCTC NEW', 'RailOne']
                .map(
                  (site) => ChoiceChip(
                    label: Text(site),
                    selected: bookingSite == site,
                    onSelected: (_) => _selectSite(context, site),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 24.0),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  key: const Key('fromField'),
                  onPressed: onPickFrom,
                  child: Text(fromCode.isEmpty ? '—' : fromCode),
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: OutlinedButton(
                  key: const Key('toField'),
                  onPressed: onPickTo,
                  child: Text(toCode.isEmpty ? '—' : toCode),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12.0),
          const Text('Select station', style: TextStyle(fontSize: 11.0)),
          const Text('Check code', style: TextStyle(fontSize: 11.0)),
          if (onDateChanged != null) ...<Widget>[
            const SizedBox(height: 12.0),
            OutlinedButton.icon(
              key: const Key('journeyDateBtn'),
              onPressed: () => _pickDate(context),
              icon: const Icon(Icons.calendar_today, size: 16.0),
              label: Text(
                journeyDate.isEmpty ? 'Select journey date' : journeyDate,
              ),
            ),
          ],
          const SizedBox(height: 12.0),
          Text(
            trainNumber.isEmpty
                ? 'Class: $travelClass · Quota: $quota'
                : 'Train: $trainNumber · $travelClass · $quota',
            key: const Key('plannerSelectionSummary'),
            style: const TextStyle(fontSize: 12.0),
          ),
          if (onScheduleDelayChanged != null) ...<Widget>[
            const SizedBox(height: 8.0),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Timing offset (sd): ${scheduleDelay}s',
                    key: const Key('scheduleDelayText'),
                    style: const TextStyle(fontSize: 11.0),
                  ),
                ),
                IconButton(
                  key: const Key('sdDecBtn'),
                  icon: const Icon(Icons.remove),
                  onPressed: () => onScheduleDelayChanged!(scheduleDelay - 1),
                ),
                IconButton(
                  key: const Key('sdIncBtn'),
                  icon: const Icon(Icons.add),
                  onPressed: () => onScheduleDelayChanged!(scheduleDelay + 1),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12.0),
          ElevatedButton(
            onPressed: onOpenTrainSearch,
            child: const Text('Train number or name'),
          ),
          const SizedBox(height: 12.0),
          ElevatedButton(
            onPressed: onOpenSeatsSummary,
            child: const Text('Seats'),
          ),
        ],
      ),
    );
  }
}
