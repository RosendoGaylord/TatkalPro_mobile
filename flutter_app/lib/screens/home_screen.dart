// Reconstructed executable Flutter representation of `dUg` R8519 & R8535.
// Uses verified labels & layout doubles (22.0, 11.0); colors use default Theme
// (raw ARGB constants from binary heap are not invented).
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.hasIrctcAccount,
    required this.passengerCount,
    required this.hasPaymentMethod,
    required this.onDestinationTap,
  });

  /// Exact 8 destinations from `dUg` `R8519` (2,060 B).
  static const List<String> destinations = <String>[
    'Booking agent',
    'My bookings',
    'Passengers',
    'Payment',
    'IRCTC account',
    'Licence',
    'User guide',
    'Help',
  ];

  final bool hasIrctcAccount;
  final int passengerCount;
  final bool hasPaymentMethod;
  final ValueChanged<String> onDestinationTap;

  @override
  Widget build(BuildContext context) {
    final checks = <({String title, String subtitle, bool ready})>[
      (
        title: 'IRCTC account',
        subtitle: hasIrctcAccount ? 'Ready' : 'Add your IRCTC login',
        ready: hasIrctcAccount,
      ),
      (
        title: 'Passengers',
        subtitle: passengerCount > 0
            ? '$passengerCount passenger'
            : 'Add at least 1 passenger',
        ready: passengerCount > 0,
      ),
      (
        title: 'Payment',
        subtitle: hasPaymentMethod ? 'Ready' : 'Incomplete',
        ready: hasPaymentMethod,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('TatkalPro')),
      body: ListView(
        padding: const EdgeInsets.all(12.0),
        children: <Widget>[
          const Text(
            'TatkalPro',
            style: TextStyle(fontSize: 22.0, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12.0),
          ...checks.map(
            (c) => Card(
              child: ListTile(
                title: Text(c.title),
                subtitle: Text(c.subtitle, style: const TextStyle(fontSize: 11.0)),
                trailing: Text(c.ready ? 'Ready' : 'Incomplete'),
              ),
            ),
          ),
          const Divider(),
          ...destinations.map(
            (dest) => ListTile(
              key: Key('menu_$dest'),
              title: Text(dest),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onDestinationTap(dest),
            ),
          ),
        ],
      ),
    );
  }
}
