// Reconstructed executable Flutter representation of `bHg` R7061 & R7063.
// Supports both Add and Edit modes (`initialPassenger`).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class RecoveredPassenger {
  const RecoveredPassenger({
    required this.fullName,
    required this.age,
    required this.gender,
    required this.berth,
    required this.catering,
  });

  final String fullName;
  final int age;
  final String gender;
  final String berth;
  final String catering;
}

class PassengerFormScreen extends StatefulWidget {
  const PassengerFormScreen({
    super.key,
    this.isEditing = false,
    this.initialPassenger,
    required this.onSaved,
  });

  final bool isEditing;
  final RecoveredPassenger? initialPassenger;
  final ValueChanged<RecoveredPassenger> onSaved;

  @override
  State<PassengerFormScreen> createState() => _PassengerFormScreenState();
}

class _PassengerFormScreenState extends State<PassengerFormScreen> {
  late final TextEditingController _nameCtrl = TextEditingController(
    text: widget.initialPassenger?.fullName ?? '',
  );
  late final TextEditingController _ageCtrl = TextEditingController(
    text: widget.initialPassenger != null ? '${widget.initialPassenger!.age}' : '',
  );
  late String _gender = widget.initialPassenger?.gender ?? 'M';
  late String _berth = widget.initialPassenger?.berth ?? 'LB';
  late String _catering = widget.initialPassenger?.catering ?? 'V';
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameCtrl.text.trim();
    final age = int.tryParse(_ageCtrl.text.trim());
    if (name.length < 2) {
      setState(() => _error = 'Enter the full name (at least 2 letters)');
      return;
    }
    if (age == null || age < 1 || age > 125) {
      setState(() => _error = 'Enter age between 1 and 125');
      return;
    }
    setState(() => _error = null);
    widget.onSaved(
      RecoveredPassenger(
        fullName: name,
        age: age,
        gender: _gender,
        berth: _berth,
        catering: _catering,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Passenger' : 'Add Passenger'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12.0),
        children: <Widget>[
          TextField(
            key: const Key('paxNameField'),
            controller: _nameCtrl,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z ]')),
              LengthLimitingTextInputFormatter(16),
            ],
            decoration: const InputDecoration(
              labelText: 'Full Name (as on ID, max 16 letters)',
            ),
          ),
          const SizedBox(height: 12.0),
          TextField(
            key: const Key('paxAgeField'),
            controller: _ageCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Age'),
          ),
          const SizedBox(height: 12.0),
          DropdownButtonFormField<String>(
            initialValue: _gender,
            decoration: const InputDecoration(labelText: 'Gender'),
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem(value: 'M', child: Text('Male')),
              DropdownMenuItem(value: 'F', child: Text('Female')),
              DropdownMenuItem(value: 'T', child: Text('Transgender')),
            ],
            onChanged: (v) => setState(() => _gender = v ?? 'M'),
          ),
          const SizedBox(height: 12.0),
          DropdownButtonFormField<String>(
            initialValue: _berth,
            decoration: const InputDecoration(labelText: 'Berth'),
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem(value: 'LB', child: Text('LB')),
              DropdownMenuItem(value: 'MB', child: Text('MB')),
              DropdownMenuItem(value: 'UB', child: Text('UB')),
            ],
            onChanged: (v) => setState(() => _berth = v ?? 'LB'),
          ),
          const SizedBox(height: 12.0),
          DropdownButtonFormField<String>(
            initialValue: _catering,
            decoration: const InputDecoration(labelText: 'Catering'),
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem(value: 'V', child: Text('V')),
              DropdownMenuItem(value: 'N', child: Text('N')),
            ],
            onChanged: (v) => setState(() => _catering = v ?? 'V'),
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: 12.0),
            Text(_error!, key: const Key('paxErrorText')),
          ],
          const SizedBox(height: 24.0),
          ElevatedButton(
            key: const Key('paxSubmitBtn'),
            onPressed: _submit,
            child: Text(
              widget.isEditing ? 'Update Passenger' : 'Add Passenger',
            ),
          ),
        ],
      ),
    );
  }
}
