// Reconstructed offline executable representation of `kIg` PNR Lookup
// (`R7807`, `R7808`, `R7821`, `R7832`). No live railway network requests are made;
// backend `tatkalpro/rail` (`q11.f`) remains unlinked in offline recovery builds.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/recovered_models.dart';

class PnrLookupScreen extends StatefulWidget {
  const PnrLookupScreen({
    super.key,
    this.onLookupRequested,
  });

  /// Optional offline fixture/callback; returns raw status text (e.g. 'CNF').
  final Future<String> Function(String pnr)? onLookupRequested;

  @override
  State<PnrLookupScreen> createState() => _PnrLookupScreenState();
}

class _PnrLookupScreenState extends State<PnrLookupScreen> {
  final TextEditingController _ctrl = TextEditingController();
  String? _error;
  String? _result;
  String? _bucket;
  bool _loading = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pnr = _ctrl.text.trim();
    if (!PnrRules.isValidPnr(pnr)) {
      setState(() {
        _error = PnrRules.tenDigitError;
        _result = null;
        _bucket = null;
      });
      return;
    }
    final cb = widget.onLookupRequested;
    if (cb == null) {
      setState(() {
        _error = null;
        _result = 'Offline recovery mode — live PNR backend not connected.';
        _bucket = 'OTHER';
      });
      return;
    }
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      final raw = await cb(pnr);
      if (!mounted) return;
      setState(() {
        _result = raw;
        _bucket = PnrRules.classifyStatus(raw);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PNR Status')),
      body: ListView(
        padding: const EdgeInsets.all(12.0),
        children: <Widget>[
          const Text(
            PnrRules.tenDigitHint,
            style: TextStyle(fontSize: 12.0),
          ),
          const SizedBox(height: 12.0),
          TextField(
            key: const Key('pnrInputField'),
            controller: _ctrl,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            decoration: const InputDecoration(
              labelText: '10-digit PNR',
            ),
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: 8.0),
            Text(_error!, key: const Key('pnrErrorText')),
          ],
          const SizedBox(height: 16.0),
          ElevatedButton(
            key: const Key('pnrLookupBtn'),
            onPressed: _loading ? null : _submit,
            child: Text(_loading ? 'Checking…' : 'Check PNR'),
          ),
          if (_result != null) ...<Widget>[
            const SizedBox(height: 16.0),
            Card(
              child: ListTile(
                key: const Key('pnrResultCard'),
                title: Text(_result!),
                subtitle: Text('Bucket: ${_bucket ?? 'OTHER'}'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
