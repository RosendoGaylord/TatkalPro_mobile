// Reconstructed offline payment preference representation (`hUg` `R9531`,
// `R9535`–`R9537`, plus `R08771`/`R07012` normalization).
// STRICTLY offline preference selection — no live payment calls, no card CVV/PIN
// storage or capture.
import 'package:flutter/material.dart';

import '../domain/recovered_models.dart';

class PaymentMethodScreen extends StatefulWidget {
  const PaymentMethodScreen({
    super.key,
    required this.initialProvider,
    required this.initialUpiMode,
    required this.initialUpiId,
    required this.onSave,
  });

  final String initialProvider;
  final String initialUpiMode;
  final String initialUpiId;
  final void Function({
    required String provider,
    required String mode,
    required String upiId,
  }) onSave;

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  late String _provider = widget.initialProvider.isEmpty
      ? 'PHONEPE'
      : widget.initialProvider;
  late String _upiMode =
      upiModes.contains(widget.initialUpiMode) ? widget.initialUpiMode : 'APP';
  late final TextEditingController _upiCtrl =
      TextEditingController(text: widget.initialUpiId);

  @override
  void dispose() {
    _upiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalized = normalizeSavedProvider(_provider);
    final group = paymentDisplayGroup(normalized);
    final allProviders = <String>[
      ...paymentProviderCodes,
      ...cardAndWalletProviderCodes,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      body: ListView(
        padding: const EdgeInsets.all(12.0),
        children: <Widget>[
          const Text(
            'Offline preference recovery only. No live payments or card secrets are handled.',
            style: TextStyle(fontSize: 12.0),
          ),
          const SizedBox(height: 12.0),
          DropdownButtonFormField<String>(
            key: const Key('paymentProviderDropdown'),
            initialValue: allProviders.contains(_provider) ? _provider : 'PHONEPE',
            decoration: const InputDecoration(labelText: 'Provider'),
            items: allProviders
                .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                .toList(),
            onChanged: (v) => setState(() => _provider = v ?? 'PHONEPE'),
          ),
          const SizedBox(height: 8.0),
          Text(
            'Saved as: $normalized · Group: $group',
            key: const Key('paymentNormalizationText'),
            style: const TextStyle(fontSize: 11.0),
          ),
          const SizedBox(height: 16.0),
          const Text('UPI mode', style: TextStyle(fontSize: 13.0)),
          const SizedBox(height: 8.0),
          Wrap(
            spacing: 12.0,
            children: upiModes
                .map(
                  (m) => ChoiceChip(
                    label: Text(m),
                    selected: _upiMode == m,
                    onSelected: (_) => setState(() => _upiMode = m),
                  ),
                )
                .toList(),
          ),
          if (_upiMode == 'ID') ...<Widget>[
            const SizedBox(height: 12.0),
            TextField(
              key: const Key('upiIdField'),
              controller: _upiCtrl,
              decoration: const InputDecoration(
                labelText: 'UPI ID (synthetic test values only)',
              ),
            ),
          ],
          const SizedBox(height: 24.0),
          ElevatedButton(
            key: const Key('savePaymentBtn'),
            onPressed: () {
              widget.onSave(
                provider: _provider,
                mode: _upiMode,
                upiId: _upiCtrl.text.trim(),
              );
              Navigator.of(context).pop();
            },
            child: const Text('Save preference'),
          ),
        ],
      ),
    );
  }
}
