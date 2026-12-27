// Reconstructed Help / User Guide screen (`vTg` `R11240`, `R11244`).
// Uses only verified non-personal public URL constants; personal contact
// email/phone values remain redacted.
import 'package:flutter/material.dart';

import '../domain/recovered_models.dart';
import '../platform/native_adapters.dart';

class HelpGuideScreen extends StatelessWidget {
  const HelpGuideScreen({
    super.key,
    required this.title,
    required this.launcher,
    this.onCheckUpdate,
  });

  final String title;
  final ExternalLauncher launcher;
  final VoidCallback? onCheckUpdate;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(12.0),
        children: <Widget>[
          ListTile(
            key: const Key('openHomeUrlTile'),
            leading: const Icon(Icons.public),
            title: const Text('TatkalPro website'),
            subtitle: const Text(PublicAppLinks.homeUrl),
            onTap: () => launcher.openPublicHttpsUrl(PublicAppLinks.homeUrl),
          ),
          ListTile(
            key: const Key('openHowToUrlTile'),
            leading: const Icon(Icons.menu_book),
            title: const Text('User guide'),
            subtitle: const Text(PublicAppLinks.howToUrl),
            onTap: () => launcher.openPublicHttpsUrl(PublicAppLinks.howToUrl),
          ),
          const ListTile(
            leading: Icon(Icons.support_agent),
            title: Text('Support contact'),
            subtitle: Text('Redacted in public recovery repository.'),
          ),
          if (onCheckUpdate != null)
            ListTile(
              key: const Key('openUpdateDialogTile'),
              leading: const Icon(Icons.system_update),
              title: const Text('Update prompt preview'),
              subtitle: const Text('xUg R8610 / R8972'),
              onTap: onCheckUpdate,
            ),
        ],
      ),
    );
  }
}
