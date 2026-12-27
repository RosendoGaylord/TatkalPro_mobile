// Reconstructed read-only Licence info screen (`eUg` `R8741`).
// Original `tp_license_v1` verification logic is preserved completely untouched
// — no bypass, key extraction, or fake activation is implemented.
import 'package:flutter/material.dart';

import '../domain/recovered_models.dart';
import '../platform/native_adapters.dart';
import '../state/app_state.dart';

class LicenceInfoScreen extends StatelessWidget {
  const LicenceInfoScreen({
    super.key,
    required this.launcher,
    this.versionProvider,
  });

  final ExternalLauncher launcher;
  final AppVersionProvider? versionProvider;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Licence')),
      body: ListView(
        padding: const EdgeInsets.all(12.0),
        children: <Widget>[
          const Card(
            child: ListTile(
              title: Text('Storage key preserved'),
              subtitle: Text(
                'Key `${RecoveredStorageSchema.licenseKey}` is preserved untouched. Original licensing verification is not bypassed.',
              ),
            ),
          ),
          if (versionProvider != null)
            FutureBuilder<({String version, String buildNumber})>(
              future: versionProvider!.getVersion(),
              builder: (_, snap) {
                final data = snap.data;
                if (data == null) return const SizedBox.shrink();
                return Card(
                  child: ListTile(
                    title: const Text('App version'),
                    subtitle: Text('${data.version}+${data.buildNumber}'),
                  ),
                );
              },
            ),
          const SizedBox(height: 12.0),
          ElevatedButton.icon(
            key: const Key('openBuySiteBtn'),
            onPressed: () =>
                launcher.openPublicHttpsUrl(PublicAppLinks.buyBaseUrl),
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open purchase page'),
          ),
          const SizedBox(height: 8.0),
          const Text(
            PublicAppLinks.buyBaseUrl,
            style: TextStyle(fontSize: 11.0),
          ),
        ],
      ),
    );
  }
}
