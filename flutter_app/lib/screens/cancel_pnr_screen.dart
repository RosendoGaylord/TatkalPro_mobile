// Reconstructed offline executable representation of `bUg` Cancel PNR
// (`R9499`, `R9503`, `R9506`, `R9509`). No live cancellation requests are sent.
import 'package:flutter/material.dart';

import '../domain/recovered_models.dart';

class CancelPnrScreen extends StatefulWidget {
  const CancelPnrScreen({
    super.key,
    required this.pnr,
    required this.passengerNames,
    this.refundShown = '',
    this.irctcMessage = '',
    this.onConfirmCancel,
  });

  final String pnr;
  final List<String> passengerNames;
  final String refundShown;
  final String irctcMessage;
  /// Callback receives selected indices or `'all'` (matching `bUg` `R9506`).
  final ValueChanged<String>? onConfirmCancel;

  @override
  State<CancelPnrScreen> createState() => _CancelPnrScreenState();
}

class _CancelPnrScreenState extends State<CancelPnrScreen> {
  final Set<int> _selected = <int>{};
  String? _status;

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < widget.passengerNames.length; i++) {
      _selected.add(i);
    }
  }

  Future<void> _showConfirm() async {
    final allSelected = _selected.length == widget.passengerNames.length;
    final payload = allSelected
        ? 'all'
        : (_selected.toList()..sort()).join(',');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Cancel PNR ${widget.pnr}'),
        content: Text(
          CancelPnrFormatter.confirmationBody(
            pnr: widget.pnr,
            irctcMessage: widget.irctcMessage,
            refundShown: widget.refundShown,
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          ElevatedButton(
            key: const Key('confirmCancelPnrBtn'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    widget.onConfirmCancel?.call(payload);
    setState(() {
      _status = widget.onConfirmCancel == null
          ? 'Offline recovery mode — no live cancellation sent ($payload).'
          : 'Cancellation callback invoked ($payload).';
    });
  }

  @override
  Widget build(BuildContext context) {
    final allSelected = _selected.length == widget.passengerNames.length;
    final selectedNames = (_selected.toList()..sort())
        .map((i) => widget.passengerNames[i])
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text('Cancel PNR ${widget.pnr}')),
      body: ListView(
        padding: const EdgeInsets.all(12.0),
        children: <Widget>[
          Text(
            CancelPnrFormatter.selectorTitle(widget.pnr),
            style: const TextStyle(fontSize: 15.0, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8.0),
          Text(
            allSelected
                ? CancelPnrFormatter.allLabel(widget.passengerNames.length)
                : CancelPnrFormatter.onlyLabel(selectedNames),
            key: const Key('cancelSelectionSummary'),
          ),
          const SizedBox(height: 8.0),
          ...List<Widget>.generate(widget.passengerNames.length, (idx) {
            return CheckboxListTile(
              key: Key('cancelPax_$idx'),
              title: Text(widget.passengerNames[idx]),
              value: _selected.contains(idx),
              onChanged: (checked) => setState(() {
                if (checked == true) {
                  _selected.add(idx);
                } else {
                  _selected.remove(idx);
                }
              }),
            );
          }),
          const SizedBox(height: 16.0),
          ElevatedButton(
            key: const Key('reviewCancelPnrBtn'),
            onPressed: _selected.isEmpty ? null : _showConfirm,
            child: const Text('Review cancellation'),
          ),
          if (_status != null) ...<Widget>[
            const SizedBox(height: 12.0),
            Text(_status!, key: const Key('cancelStatusText')),
          ],
        ],
      ),
    );
  }
}
