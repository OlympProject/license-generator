import 'dart:convert';
import 'dart:typed_data';

import '../crypto/ed25519.dart';
import '../models/license_header.dart';
import '../models/license_payload.dart';
import '../models/verify_result.dart';
import '../util/canonical_json.dart';
import '../validation/license_validator.dart';
import '../validation/uuid_validator.dart';
import 'base64url.dart';

const String olympLicensePrefix = 'OLYMP-LIC-';

String buildSigningInput({
  required LicenseHeader header,
  required LicensePayload payload,
}) {
  validateLicenseHeader(header);
  validateLicensePayload(payload);

  final String encodedHeader = encodeBase64UrlNoPadding(
    utf8.encode(canonicalizeLicenseJson(header.toJson())),
  );
  final String encodedPayload = encodeBase64UrlNoPadding(
    utf8.encode(canonicalizeLicenseJson(payload.toJson())),
  );

  return '$encodedHeader.$encodedPayload';
}

Future<String> generateLicenseKey({
  required LicenseHeader header,
  required LicensePayload payload,
  required Uint8List privateKeySeed,
}) async {
  final String signingInput = buildSigningInput(header: header, payload: payload);
  final Uint8List signature = await signEd25519(
    message: utf8.encode(signingInput),
    privateKeySeed: privateKeySeed,
  );
  return '$signingInput.${encodeBase64UrlNoPadding(signature)}';
}

LicenseHeader parseLicenseHeader(String licenseKey) {
  final List<String> parts = _splitLicenseKey(licenseKey);
  final Map<String, Object?> json = Map<String, Object?>.from(
    jsonDecode(utf8.decode(decodeBase64UrlNoPadding(parts[0])))
        as Map<String, Object?>,
  );
  final LicenseHeader header = LicenseHeader.fromJson(json);
  validateLicenseHeader(header);
  return header;
}

LicensePayload parseLicensePayload(String licenseKey) {
  final List<String> parts = _splitLicenseKey(licenseKey);
  final Map<String, Object?> json = Map<String, Object?>.from(
    jsonDecode(utf8.decode(decodeBase64UrlNoPadding(parts[1])))
        as Map<String, Object?>,
  );
  final LicensePayload payload = LicensePayload.fromJson(json);
  validateLicensePayload(payload);
  return payload;
}

Future<VerifiedLicense> verifyLicense({
  required String licenseKey,
  required Uint8List publicKey,
  required VerifyLicenseOptions options,
}) async {
  final DateTime evaluatedAt = (options.nowOverride ?? DateTime.now()).toUtc();
  final List<String> errors = <String>[];
  LicenseHeader? header;
  LicensePayload? payload;
  bool signatureValid = false;

  try {
    header = parseLicenseHeader(licenseKey);
    payload = parseLicensePayload(licenseKey);
    final List<String> parts = _splitLicenseKey(licenseKey);
    signatureValid = await verifyEd25519Signature(
      message: utf8.encode('${parts[0]}.${parts[1]}'),
      signature: decodeBase64UrlNoPadding(parts[2]),
      publicKey: publicKey,
    );
    if (!signatureValid) {
      errors.add('Signature verification failed.');
    }
  } on Object catch (error) {
    errors.add(error.toString());
  }

  bool productValid = false;
  bool productExpired = false;
  bool supportExpired = false;
  bool instanceBindingValid = false;

  if (payload != null) {
    if (payload.iss != options.expectedIssuer) {
      errors.add(
        'Issuer mismatch. Expected ${options.expectedIssuer}, got ${payload.iss}.',
      );
    } else {
      productValid = true;
    }

    if (payload.exp != null && evaluatedAt.isAfter(payload.exp!)) {
      productExpired = true;
      productValid = false;
      errors.add('Product entitlement expired at ${payload.exp!.toIso8601String()}.');
    }

    if (payload.supportExp != null &&
        evaluatedAt.isAfter(payload.supportExp!)) {
      supportExpired = true;
    }

    if (!isValidUuid(options.localInstanceId)) {
      errors.add('Local instanceId is not a valid UUID.');
    } else if (payload.instanceBinding.boundInstanceId !=
        options.localInstanceId) {
      errors.add('Instance binding mismatch.');
    } else {
      instanceBindingValid = true;
    }
  }

  final bool overallValid = signatureValid &&
      productValid &&
      !productExpired &&
      instanceBindingValid;

  return VerifiedLicense(
    header: header,
    payload: payload,
    signatureValid: signatureValid,
    productValid: productValid,
    productExpired: productExpired,
    supportExpired: supportExpired,
    instanceBindingValid: instanceBindingValid,
    overallValid: overallValid,
    errors: List<String>.unmodifiable(errors),
    evaluatedAt: evaluatedAt,
  );
}

List<String> _splitLicenseKey(String licenseKey) {
  final String normalized = licenseKey.trim().startsWith(olympLicensePrefix)
      ? licenseKey.trim().substring(olympLicensePrefix.length)
      : licenseKey.trim();

  final List<String> parts = normalized.split('.');
  if (parts.length != 3 || parts.any((String part) => part.trim().isEmpty)) {
    throw const FormatException(
      'License key must consist of exactly three dot-separated segments.',
    );
  }

  return parts;
}

