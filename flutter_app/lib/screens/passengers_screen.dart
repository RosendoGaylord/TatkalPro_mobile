// Reconstructed executable passenger list screen (`bHg` R7080 subtitle format)
// wired to PassengerFormScreen for Add, Edit, Delete, and max-6 enforcement (`R07064`/`R07065`).
import 'package:flutter/material.dart';

import '../domain/recovered_models.dart';
import 'passenger_form_screen.dart';

class PassengersScreen extends StatelessWidget {
  const PassengersScreen({
    super.key,
    required this.passengers,
    required this.onAdd,
    required this.onEdit,
    this.onDelete,
  });

  final List<RecoveredPassenger> passengers;
  final VoidCallback onAdd;
  final void Function(int index, RecoveredPassenger existing) onEdit;
  final ValueChanged<int>? onDelete;

  @override
  Widget build(BuildContext context) {
    final canAdd = passengers.length < PassengerFormOptions.maxPassengers;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Passengers (${passengers.length}/${PassengerFormOptions.maxPassengers})',
        ),
      ),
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
                  subtitle: Text(
                    'Age ${p.age} · ${p.gender} · ${p.berth} · ${p.catering}',
                  ),
                  onTap: () => onEdit(index, p),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      IconButton(
                        key: Key('editPaxBtn_$index'),
                        icon: const Icon(Icons.edit),
                        onPressed: () => onEdit(index, p),
                      ),
                      if (onDelete != null)
                        IconButton(
                          key: Key('deletePaxBtn_$index'),
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => onDelete!(index),
                        ),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        key: const Key('addPaxFab'),
        onPressed: canAdd
            ? onAdd
            : () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Maximum 6 passengers allowed'),
                  ),
                ),
        child: const Icon(Icons.add),
      ),
    );
  }
}
