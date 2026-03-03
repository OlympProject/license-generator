import 'package:license_core/license_core.dart';

class LicenseGenerationResult {
  const LicenseGenerationResult({
    required this.licenseKey,
    required this.prefixedLicenseKey,
    required this.header,
    required this.payload,
  });

  final String licenseKey;
  final String prefixedLicenseKey;
  final LicenseHeader header;
  final LicensePayload payload;
}

