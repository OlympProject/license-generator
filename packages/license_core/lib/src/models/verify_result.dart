import 'license_header.dart';
import 'license_payload.dart';

class VerifyLicenseOptions {
  const VerifyLicenseOptions({
    required this.expectedIssuer,
    required this.localInstanceId,
    this.nowOverride,
  });

  final String expectedIssuer;
  final String localInstanceId;
  final DateTime? nowOverride;
}

class VerifiedLicense {
  const VerifiedLicense({
    required this.header,
    required this.payload,
    required this.signatureValid,
    required this.productValid,
    required this.productExpired,
    required this.supportExpired,
    required this.instanceBindingValid,
    required this.overallValid,
    required this.errors,
    required this.evaluatedAt,
  });

  final LicenseHeader? header;
  final LicensePayload? payload;
  final bool signatureValid;
  final bool productValid;
  final bool productExpired;
  final bool supportExpired;
  final bool instanceBindingValid;
  final bool overallValid;
  final List<String> errors;
  final DateTime evaluatedAt;
}

