import 'package:flutter/material.dart';
import 'package:license_core/license_core.dart';

import '../../core/models/license_draft.dart';
import '../../core/state/app_controller.dart';
import '../../core/utils/constants.dart';
import '../../widgets/pretty_json_card.dart';
import '../../widgets/status_banner.dart';

class CreateLicenseScreen extends StatefulWidget {
  const CreateLicenseScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<CreateLicenseScreen> createState() => _CreateLicenseScreenState();
}

class _CreateLicenseScreenState extends State<CreateLicenseScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _customerController = TextEditingController();
  final TextEditingController _instanceController = TextEditingController();
  final TextEditingController _maxUsersController =
      TextEditingController(text: '0');

  String _product = defaultProducts.first;
  final Set<String> _selectedModules = defaultModules.toSet();
  bool _lifetime = true;
  bool _supportLifetime = true;
  DateTime? _exp;
  DateTime? _supportExp;
  bool _branding = false;
  String _updatesChannel = updatesChannels.first;

  @override
  void dispose() {
    _customerController.dispose();
    _instanceController.dispose();
    _maxUsersController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool canGenerate = widget.controller.activeKey != null;
    final String nextLicenseId = widget.controller.previewNextLicenseId();
    final result = widget.controller.lastGeneratedLicense;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        StatusBanner(
          message: widget.controller.statusMessage,
          error: widget.controller.errorMessage,
        ),
        if (!canGenerate)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Create a key and set it active before generating licenses.'),
            ),
          ),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Create License', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              Text('Next License ID: $nextLicenseId'),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _product,
                decoration: const InputDecoration(
                  labelText: 'Product',
                  border: OutlineInputBorder(),
                ),
                items: defaultProducts
                    .map(
                      (String value) => DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (String? value) {
                  if (value != null) {
                    setState(() => _product = value);
                  }
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _customerController,
                decoration: const InputDecoration(
                  labelText: 'Customer',
                  border: OutlineInputBorder(),
                ),
                validator: (String? value) =>
                    value == null || value.trim().isEmpty ? 'Customer is required.' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _instanceController,
                decoration: const InputDecoration(
                  labelText: 'Instance ID',
                  hintText: '11111111-2222-4333-8444-555555555555',
                  border: OutlineInputBorder(),
                ),
                validator: (String? value) {
                  if (value == null || !isValidUuid(value.trim())) {
                    return 'A valid UUID instanceId is required.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: defaultModules
                    .map(
                      (String module) => FilterChip(
                        label: Text(module),
                        selected: _selectedModules.contains(module),
                        onSelected: (bool selected) {
                          setState(() {
                            if (selected) {
                              _selectedModules.add(module);
                            } else {
                              _selectedModules.remove(module);
                            }
                          });
                        },
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _maxUsersController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Max Users (0 = unlimited)',
                  border: OutlineInputBorder(),
                ),
                validator: (String? value) {
                  final int? parsed = int.tryParse(value ?? '');
                  if (parsed == null || parsed < 0) {
                    return 'Max users must be a number >= 0.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                value: _lifetime,
                onChanged: (bool value) => setState(() => _lifetime = value),
                title: const Text('Lifetime product entitlement'),
              ),
              if (!_lifetime)
                TextButton.icon(
                  onPressed: () => _pickDate(
                    context,
                    initialDate: _exp ?? DateTime.now(),
                    onPicked: (DateTime date) => setState(() => _exp = date),
                  ),
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    _exp == null
                        ? 'Select product expiry date'
                        : 'Product expiry: ${_exp!.toIso8601String().split('T').first}',
                  ),
                ),
              SwitchListTile(
                value: _supportLifetime,
                onChanged: (bool value) => setState(() => _supportLifetime = value),
                title: const Text('Unlimited support entitlement'),
              ),
              if (!_supportLifetime)
                TextButton.icon(
                  onPressed: () => _pickDate(
                    context,
                    initialDate: _supportExp ?? DateTime.now(),
                    onPicked: (DateTime date) => setState(() => _supportExp = date),
                  ),
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    _supportExp == null
                        ? 'Select support expiry date'
                        : 'Support expiry: ${_supportExp!.toIso8601String().split('T').first}',
                  ),
                ),
              CheckboxListTile(
                value: _branding,
                onChanged: (bool? value) => setState(() => _branding = value ?? false),
                title: const Text('Branding'),
              ),
              DropdownButtonFormField<String>(
                initialValue: _updatesChannel,
                decoration: const InputDecoration(
                  labelText: 'Updates Channel',
                  border: OutlineInputBorder(),
                ),
                items: updatesChannels
                    .map(
                      (String value) => DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (String? value) {
                  if (value != null) {
                    setState(() => _updatesChannel = value);
                  }
                },
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: <Widget>[
                  FilledButton.icon(
                    onPressed: canGenerate ? _generateLicense : null,
                    icon: const Icon(Icons.bolt_outlined),
                    label: const Text('Generate License Key'),
                  ),
                  OutlinedButton.icon(
                    onPressed:
                        result == null ? null : widget.controller.copyGeneratedLicense,
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Copy to Clipboard'),
                  ),
                  OutlinedButton.icon(
                    onPressed: result == null
                        ? null
                        : widget.controller.exportGeneratedLicense,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Export License Key'),
                  ),
                  OutlinedButton.icon(
                    onPressed:
                        result == null ? null : widget.controller.exportGeneratedPayload,
                    icon: const Icon(Icons.data_object_outlined),
                    label: const Text('Export Payload'),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (result != null) ...<Widget>[
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SelectableText(result.prefixedLicenseKey),
            ),
          ),
          const SizedBox(height: 16),
          PrettyJsonCard(title: 'Header', data: result.header.toJson()),
          const SizedBox(height: 16),
          PrettyJsonCard(title: 'Payload', data: result.payload.toJson()),
        ],
      ],
    );
  }

  Future<void> _generateLicense() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (!_lifetime && _exp == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Select a product expiry date.')));
      return;
    }
    if (!_supportLifetime && _supportExp == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Select a support expiry date.')));
      return;
    }

    final LicenseDraft draft = LicenseDraft(
      iss: _product,
      customer: _customerController.text,
      instanceId: _instanceController.text,
      modules: _selectedModules.toList(growable: false),
      maxUsers: int.parse(_maxUsersController.text),
      lifetime: _lifetime,
      exp: _exp == null ? null : DateTime.utc(_exp!.year, _exp!.month, _exp!.day),
      supportLifetime: _supportLifetime,
      supportExp: _supportExp == null
          ? null
          : DateTime.utc(_supportExp!.year, _supportExp!.month, _supportExp!.day),
      branding: _branding,
      updatesChannel: _updatesChannel,
    );
    await widget.controller.generateLicense(draft);
  }

  Future<void> _pickDate(
    BuildContext context, {
    required DateTime initialDate,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 20),
    );
    if (picked != null) {
      onPicked(picked);
    }
  }
}
