// Reconstructed executable passenger list screen (`bHg` R7080 subtitle format)
// wired to PassengerFormScreen for both Add and Edit operations.
import 'package:flutter/material.dart';

import 'passenger_form_screen.dart';

class PassengersScreen extends StatelessWidget {
  const PassengersScreen({
    super.key,
    required this.passengers,
    required this.onAdd,
    required this.onEdit,
  });

  final List<RecoveredPassenger> passengers;
  final VoidCallback onAdd;
  final void Function(int index, RecoveredPassenger existing) onEdit;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Passengers')),
      body: passengers.isEmpty
          ? const Center(child: Text('Add at least 1 passenger'))
          : ListView.builder(
              itemCount: passengers.length,
              itemBuilder: (_, index) {
                final p = passengers[index];
                return ListTile(
                  key: Key('paxRow_$index'),
                  title: Text(p.fullName),
                  // Matches bHg R7080 subtitle pattern ('Age ' · '...')
                  subtitle: Text('Age ${p.age} · ${p.gender} · ${p.berth}'),
                  trailing: const Icon(Icons.edit),
                  onTap: () => onEdit(index, p),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        key: const Key('addPaxFab'),
        onPressed: onAdd,
        child: const Icon(Icons.add),
      ),
    );
  }
}
