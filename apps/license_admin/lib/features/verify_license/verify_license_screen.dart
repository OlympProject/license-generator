import 'package:flutter/material.dart';

import '../../core/state/app_controller.dart';
import '../../widgets/pretty_json_card.dart';
import '../../widgets/status_banner.dart';

class VerifyLicenseScreen extends StatefulWidget {
  const VerifyLicenseScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<VerifyLicenseScreen> createState() => _VerifyLicenseScreenState();
}

class _VerifyLicenseScreenState extends State<VerifyLicenseScreen> {
  final TextEditingController _licenseController = TextEditingController();
  final TextEditingController _instanceController = TextEditingController();
  String _selectedKid = '';

  @override
  void dispose() {
    _licenseController.dispose();
    _instanceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.controller.lastVerificationResult;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        StatusBanner(
          message: widget.controller.statusMessage,
          error: widget.controller.errorMessage,
        ),
        TextField(
          controller: _licenseController,
          decoration: const InputDecoration(
            labelText: 'License Key',
            hintText: 'OLYMP-LIC-<header>.<payload>.<signature>',
            border: OutlineInputBorder(),
          ),
          minLines: 4,
          maxLines: 8,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _instanceController,
          decoration: const InputDecoration(
            labelText: 'Local Instance ID',
            hintText: '11111111-2222-4333-8444-555555555555',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: _selectedKid,
          decoration: const InputDecoration(
            labelText: 'Verification Key Override',
            border: OutlineInputBorder(),
          ),
          items: <DropdownMenuItem<String>>[
            const DropdownMenuItem<String>(
              value: '',
              child: Text('Auto-detect from kid'),
            ),
            ...widget.controller.keys.map(
              (key) => DropdownMenuItem<String>(
                value: key.kid,
                child: Text(key.kid),
              ),
            ),
          ],
          onChanged: (String? value) {
            setState(() {
              _selectedKid = value ?? '';
            });
          },
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => widget.controller.verifyLicenseKey(
            licenseKey: _licenseController.text,
            localInstanceId: _instanceController.text,
            selectedKid: _selectedKid.isEmpty ? null : _selectedKid,
          ),
          icon: const Icon(Icons.verified_outlined),
          label: const Text('Decode + Verify'),
        ),
        if (result != null) ...<Widget>[
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              Chip(label: Text('Signature: ${result.signatureValid}')),
              Chip(label: Text('Overall: ${result.overallValid}')),
              Chip(label: Text('Product expired: ${result.productExpired}')),
              Chip(label: Text('Support expired: ${result.supportExpired}')),
              Chip(label: Text('Binding valid: ${result.instanceBindingValid}')),
            ],
          ),
          const SizedBox(height: 16),
          if (result.header != null)
            PrettyJsonCard(title: 'Header', data: result.header!.toJson()),
          if (result.header != null) const SizedBox(height: 16),
          if (result.payload != null)
            PrettyJsonCard(title: 'Payload', data: result.payload!.toJson()),
          if (result.payload != null) const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Errors', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  if (result.errors.isEmpty)
                    const Text('No errors.')
                  else
                    ...result.errors.map((String error) => Text('- $error')),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
