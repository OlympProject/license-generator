import '../models/license_header.dart';
import '../models/license_payload.dart';
import 'uuid_validator.dart';

final RegExp _licenseIdPattern = RegExp(r'^LIC-\d{4}-\d{6}$');
const Set<String> _allowedUpdateChannels = <String>{'stable', 'beta', 'dev'};

class LicenseValidationException implements Exception {
  const LicenseValidationException(this.message);

  final String message;

  @override
  String toString() => 'LicenseValidationException: $message';
}

void validateLicenseHeader(LicenseHeader header) {
  if (header.alg != 'EdDSA') {
    throw const LicenseValidationException('Header alg must be EdDSA.');
  }
  if (header.kid.trim().isEmpty) {
    throw const LicenseValidationException('Header kid is required.');
  }
  if (header.typ != 'OLYMP-LICENSE') {
    throw const LicenseValidationException(
      'Header typ must be OLYMP-LICENSE.',
    );
  }
  if (header.v != 1) {
    throw const LicenseValidationException('Header version must be 1.');
  }
}

void validateLicensePayload(LicensePayload payload) {
  if (payload.iss.trim().isEmpty) {
    throw const LicenseValidationException('Payload iss is required.');
  }
  if (!_licenseIdPattern.hasMatch(payload.licenseId)) {
    throw const LicenseValidationException(
      'Payload licenseId must match LIC-YYYY-######.',
    );
  }
  if (payload.customer.trim().isEmpty) {
    throw const LicenseValidationException('Payload customer is required.');
  }
  if (payload.maxUsers < 0) {
    throw const LicenseValidationException('Payload maxUsers must be >= 0.');
  }
  if (payload.modules.any((String module) => module.trim().isEmpty)) {
    throw const LicenseValidationException(
      'Payload modules must not contain blank values.',
    );
  }
  if (payload.instanceBinding.mode != 'bound') {
    throw const LicenseValidationException(
      'instanceBinding.mode must always be bound.',
    );
  }
  if (!isValidUuid(payload.instanceBinding.boundInstanceId)) {
    throw const LicenseValidationException(
      'instanceBinding.boundInstanceId must be a valid UUID.',
    );
  }

  final Object? branding = payload.features['branding'];
  if (branding is! bool) {
    throw const LicenseValidationException(
      'features.branding must be a bool.',
    );
  }

  final Object? updatesChannel = payload.features['updatesChannel'];
  if (updatesChannel is! String ||
      !_allowedUpdateChannels.contains(updatesChannel)) {
    throw const LicenseValidationException(
      'features.updatesChannel must be stable, beta, or dev.',
    );
  }
}

