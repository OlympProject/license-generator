import 'package:flutter/material.dart';

import '../../core/models/key_record.dart';
import '../../core/state/app_controller.dart';
import '../../widgets/status_banner.dart';

class KeyManagementScreen extends StatefulWidget {
  const KeyManagementScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<KeyManagementScreen> createState() => _KeyManagementScreenState();
}

class _KeyManagementScreenState extends State<KeyManagementScreen> {
  final TextEditingController _importController = TextEditingController();

  @override
  void dispose() {
    _importController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        StatusBanner(
          message: widget.controller.statusMessage,
          error: widget.controller.errorMessage,
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            FilledButton.icon(
              onPressed: widget.controller.generateKeyPair,
              icon: const Icon(Icons.add),
              label: const Text('Generate New Keypair'),
            ),
            OutlinedButton.icon(
              onPressed: widget.controller.copyActivePublicKey,
              icon: const Icon(Icons.copy_all_outlined),
              label: const Text('Copy Public Key'),
            ),
            OutlinedButton.icon(
              onPressed: widget.controller.exportActivePublicKey,
              icon: const Icon(Icons.save_alt_outlined),
              label: const Text('Export Public Key'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _importController,
          decoration: const InputDecoration(
            labelText: 'Import Existing Private Key Seed',
            hintText: 'Paste Raw Base64URL Ed25519 seed',
            border: OutlineInputBorder(),
          ),
          minLines: 2,
          maxLines: 4,
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: () => widget.controller.importPrivateKeySeed(
            _importController.text,
          ),
          icon: const Icon(Icons.upload_file_outlined),
          label: const Text('Import Private Key'),
        ),
        const SizedBox(height: 24),
        Text('Known Keys', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        if (widget.controller.keys.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No keys stored yet. Generate or import one.'),
            ),
          ),
        ...widget.controller.keys.map(
          (KeyRecord key) => Card(
            child: ListTile(
              title: Text(key.kid),
              subtitle: Text(
                'Fingerprint: ${key.fingerprint}\nCreated: ${key.createdAt.toIso8601String()}',
              ),
              isThreeLine: true,
              trailing: widget.controller.activeKey?.kid == key.kid
                  ? const Chip(label: Text('Active'))
                  : TextButton(
                      onPressed: () => widget.controller.selectActiveKid(key.kid),
                      child: const Text('Set Active'),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
