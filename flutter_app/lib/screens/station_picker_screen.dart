// Reconstructed executable Flutter station selection representation (`dUg` R8572).
// Uses caller-supplied station list (synthetic fixtures in tests).
import 'package:flutter/material.dart';

class StationEntry {
  const StationEntry({required this.code, required this.name});
  final String code;
  final String name;
}

class StationPickerScreen extends StatefulWidget {
  const StationPickerScreen({
    super.key,
    required this.fieldKey,
    required this.stations,
    required this.onSelected,
  });

  final String fieldKey;
  final List<StationEntry> stations;
  final ValueChanged<StationEntry> onSelected;

  @override
  State<StationPickerScreen> createState() => _StationPickerScreenState();
}

class _StationPickerScreenState extends State<StationPickerScreen> {
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final q = _filter.trim().toLowerCase();
    final filtered = widget.stations
        .where(
          (s) =>
              q.isEmpty ||
              s.code.toLowerCase().contains(q) ||
              s.name.toLowerCase().contains(q),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Select station')),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              key: const Key('stationFilterField'),
              onChanged: (v) => setState(() => _filter = v),
              decoration: InputDecoration(
                hintText: 'Select station',
                suffixText: widget.fieldKey,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (_, idx) {
                final st = filtered[idx];
                return ListTile(
                  title: Text(st.code),
                  subtitle: Text(st.name),
                  onTap: () {
                    widget.onSelected(st);
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
