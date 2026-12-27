// Reconstructed `xUg` (`R8610`, `R8971`, `R8972`) update & install-unknown-apps dialog.
import 'package:flutter/material.dart';

import '../domain/recovered_models.dart';

class UpdateInstallDialog extends StatelessWidget {
  const UpdateInstallDialog({
    super.key,
    required this.currentVersion,
    this.requiredUpdate = false,
    this.needsInstallPermission = false,
    this.onUpdateTap,
  });

  final String currentVersion;
  final bool requiredUpdate;
  final bool needsInstallPermission;
  final VoidCallback? onUpdateTap;

  @override
  Widget build(BuildContext context) {
    final message = needsInstallPermission
        ? UpdatePromptStrings.unknownAppsMessage
        : 'Current version: $currentVersion';
    return AlertDialog(
      title: const Text(UpdatePromptStrings.title),
      content: Text(message, key: const Key('updateDialogMessage')),
      actions: <Widget>[
        if (!requiredUpdate)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Later'),
          ),
        ElevatedButton(
          key: const Key('updateDialogActionBtn'),
          onPressed: () {
            onUpdateTap?.call();
            Navigator.of(context).pop();
          },
          child: const Text('Update'),
        ),
      ],
    );
  }
}
