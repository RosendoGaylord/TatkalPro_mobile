import 'package:flutter/material.dart';

import 'history_detail.dart';

// Compatibility presentation. The original passenger summary is replaced here
// by a count in this new view only. No preference reads, writes or live actions.
class HistoryDetailPage extends StatelessWidget {
  const HistoryDetailPage({super.key, required this.detail});
  final HistoryDetail detail;
  @override
  Widget build(BuildContext context) {
    Widget field(String title, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.labelLarge),
          Text(value, softWrap: true),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Booking details')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              field('Train', detail.train),
              field('Route', detail.route),
              field('Travel Date', detail.travelDate),
              field('Class', detail.travelClass),
              field('Passenger(s)', detail.passengerCount.toString()),
              field('Status', detail.status),
              if (detail.refund != null) field('Refund ₹', detail.refund!),
            ],
          ),
        ),
      ),
    );
  }
}
