// Reconstructed executable Flutter representation of `jIg` R7736, R7778, R7787.
import 'package:flutter/material.dart';

class TrainSearchScreen extends StatefulWidget {
  const TrainSearchScreen({
    super.key,
    this.initialQuery = '',
    required this.onTrainSelected,
  });

  /// Exact 13 coach composition codes verified in `jIg` `R7736`.
  static const List<String> coachCodes = <String>[
    'ENG', 'L', 'H', 'A', 'B', 'M', 'E', 'C', 'S', 'GEN', 'D', 'UR', 'PC',
  ];

  final String initialQuery;
  final ValueChanged<String> onTrainSelected;

  @override
  State<TrainSearchScreen> createState() => _TrainSearchScreenState();
}

class _TrainSearchScreenState extends State<TrainSearchScreen> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initialQuery);
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _ctrl.text.trim();
    if (!RegExp(r'^\d{5}$').hasMatch(value)) {
      setState(() => _error = 'Enter a 5-digit train number');
      return;
    }
    setState(() => _error = null);
    widget.onTrainSelected(value);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Train number or name')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              key: const Key('trainSearchField'),
              controller: _ctrl,
              decoration: const InputDecoration(
                hintText: 'Train number or name',
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 12.0),
              Text(_error!, key: const Key('trainErrorText')),
            ],
            const SizedBox(height: 12.0),
            ElevatedButton(
              key: const Key('trainSubmitBtn'),
              onPressed: _submit,
              child: const Text('Check code'),
            ),
            const SizedBox(height: 24.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: TrainSearchScreen.coachCodes
                  .map((c) => Chip(label: Text(c)))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
