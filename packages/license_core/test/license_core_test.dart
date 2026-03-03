import 'dart:convert';
import 'dart:typed_data';

import 'package:license_core/license_core.dart';
import 'package:test/test.dart';

void main() {
  group('Base64URL codec', () {
    test('encodes and decodes without padding', () {
      final Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3, 254, 255]);
      final String encoded = encodeBase64UrlNoPadding(bytes);

      expect(encoded.contains('='), isFalse);
      expect(decodeBase64UrlNoPadding(encoded), orderedEquals(bytes));
    });

    test('rejects invalid input', () {
      expect(
        () => decodeBase64UrlNoPadding('***'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('UUID validation', () {
    test('accepts a valid UUID', () {
      expect(
        isValidUuid('11111111-2222-4333-8444-555555555555'),
        isTrue,
      );
    });

    test('rejects malformed UUIDs', () {
      expect(isValidUuid('not-a-uuid'), isFalse);
    });
  });

  group('Payload validation', () {
    test('accepts a valid payload', () {
      expect(() => validateLicensePayload(_payload()), returnsNormally);
    });

    test('rejects invalid instance binding', () {
      expect(
        () => validateLicensePayload(
          LicensePayload(
            iss: 'olympcustomer',
            licenseId: 'LIC-2026-000123',
            customer: 'Example GmbH',
            modules: const <String>[],
            maxUsers: 1,
            exp: null,
            supportExp: null,
            instanceBinding: const InstanceBinding(boundInstanceId: 'bad'),
            features: const <String, Object?>{
              'branding': true,
              'updatesChannel': 'stable',
            },
          ),
        ),
        throwsA(isA<LicenseValidationException>()),
      );
    });

    test('rejects invalid updatesChannel', () {
      expect(
        () => validateLicensePayload(
          LicensePayload(
            iss: 'olympcustomer',
            licenseId: 'LIC-2026-000123',
            customer: 'Example GmbH',
            modules: const <String>[],
            maxUsers: 1,
            exp: null,
            supportExp: null,
            instanceBinding: const InstanceBinding(
              boundInstanceId: '11111111-2222-4333-8444-555555555555',
            ),
            features: const <String, Object?>{
              'branding': true,
              'updatesChannel': 'fast',
            },
          ),
        ),
        throwsA(isA<LicenseValidationException>()),
      );
    });
  });

  group('Sign and verify', () {
    test('round-trips a valid bound license', () async {
      final Ed25519KeyMaterial keyMaterial = await generateEd25519KeyMaterial();
      final LicenseHeader header = LicenseHeader(kid: 'ed25519-testkey');
      final LicensePayload payload = _payload();
      final String licenseKey = await generateLicenseKey(
        header: header,
        payload: payload,
        privateKeySeed: keyMaterial.privateKeySeed,
      );

      final VerifiedLicense result = await verifyLicense(
        licenseKey: licenseKey,
        publicKey: keyMaterial.publicKey,
        options: VerifyLicenseOptions(
          expectedIssuer: 'olympcustomer',
          localInstanceId: '11111111-2222-4333-8444-555555555555',
          nowOverride: DateTime.utc(2026, 3, 1),
        ),
      );

      expect(result.signatureValid, isTrue);
      expect(result.productExpired, isFalse);
      expect(result.supportExpired, isFalse);
      expect(result.instanceBindingValid, isTrue);
      expect(result.overallValid, isTrue);
    });

    test('fails when payload is tampered', () async {
      final Ed25519KeyMaterial keyMaterial = await generateEd25519KeyMaterial();
      final String licenseKey = await generateLicenseKey(
        header: LicenseHeader(kid: 'ed25519-testkey'),
        payload: _payload(),
        privateKeySeed: keyMaterial.privateKeySeed,
      );

      final List<String> parts = licenseKey.split('.');
      final LicensePayload tamperedPayload = LicensePayload(
        iss: 'olympcustomer',
        licenseId: 'LIC-2026-000123',
        customer: 'Other Customer',
        modules: const <String>['inventory'],
        maxUsers: 999,
        exp: null,
        supportExp: DateTime.utc(2027, 3, 1),
        instanceBinding: const InstanceBinding(
          boundInstanceId: '11111111-2222-4333-8444-555555555555',
        ),
        features: const <String, Object?>{
          'branding': true,
          'updatesChannel': 'stable',
        },
      );
      final String tamperedKey =
          '${parts[0]}.${encodeBase64UrlNoPadding(utf8.encode(canonicalizeLicenseJson(tamperedPayload.toJson())))}.${parts[2]}';

      final VerifiedLicense result = await verifyLicense(
        licenseKey: tamperedKey,
        publicKey: keyMaterial.publicKey,
        options: VerifyLicenseOptions(
          expectedIssuer: 'olympcustomer',
          localInstanceId: '11111111-2222-4333-8444-555555555555',
          nowOverride: DateTime.utc(2026, 3, 1),
        ),
      );

      expect(result.signatureValid, isFalse);
      expect(result.overallValid, isFalse);
    });

    test('accepts the optional prefix', () async {
      final Ed25519KeyMaterial keyMaterial = await generateEd25519KeyMaterial();
      final String licenseKey = await generateLicenseKey(
        header: LicenseHeader(kid: 'ed25519-testkey'),
        payload: _payload(),
        privateKeySeed: keyMaterial.privateKeySeed,
      );

      final VerifiedLicense result = await verifyLicense(
        licenseKey: 'OLYMP-LIC-$licenseKey',
        publicKey: keyMaterial.publicKey,
        options: VerifyLicenseOptions(
          expectedIssuer: 'olympcustomer',
          localInstanceId: '11111111-2222-4333-8444-555555555555',
          nowOverride: DateTime.utc(2026, 3, 1),
        ),
      );

      expect(result.signatureValid, isTrue);
      expect(result.overallValid, isTrue);
    });

    test('marks expired support without invalidating the product', () async {
      final Ed25519KeyMaterial keyMaterial = await generateEd25519KeyMaterial();
      final String licenseKey = await generateLicenseKey(
        header: LicenseHeader(kid: 'ed25519-testkey'),
        payload: LicensePayload(
          iss: 'olympcustomer',
          licenseId: 'LIC-2026-000123',
          customer: 'Example GmbH',
          modules: const <String>['inventory'],
          maxUsers: 10,
          exp: null,
          supportExp: DateTime.utc(2026, 1, 1),
          instanceBinding: const InstanceBinding(
            boundInstanceId: '11111111-2222-4333-8444-555555555555',
          ),
          features: const <String, Object?>{
            'branding': false,
            'updatesChannel': 'stable',
          },
        ),
        privateKeySeed: keyMaterial.privateKeySeed,
      );

      final VerifiedLicense result = await verifyLicense(
        licenseKey: licenseKey,
        publicKey: keyMaterial.publicKey,
        options: VerifyLicenseOptions(
          expectedIssuer: 'olympcustomer',
          localInstanceId: '11111111-2222-4333-8444-555555555555',
          nowOverride: DateTime.utc(2026, 3, 1),
        ),
      );

      expect(result.supportExpired, isTrue);
      expect(result.overallValid, isTrue);
    });

    test('fails on instance binding mismatch', () async {
      final Ed25519KeyMaterial keyMaterial = await generateEd25519KeyMaterial();
      final String licenseKey = await generateLicenseKey(
        header: LicenseHeader(kid: 'ed25519-testkey'),
        payload: _payload(),
        privateKeySeed: keyMaterial.privateKeySeed,
      );

      final VerifiedLicense result = await verifyLicense(
        licenseKey: licenseKey,
        publicKey: keyMaterial.publicKey,
        options: VerifyLicenseOptions(
          expectedIssuer: 'olympcustomer',
          localInstanceId: 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
          nowOverride: DateTime.utc(2026, 3, 1),
        ),
      );

      expect(result.instanceBindingValid, isFalse);
      expect(result.overallValid, isFalse);
    });
  });
}

LicensePayload _payload() {
  return LicensePayload(
    iss: 'olympcustomer',
    licenseId: 'LIC-2026-000123',
    customer: 'Kundenteppich GmbH',
    modules: const <String>['inventory', 'service_orders', 'email_service'],
    maxUsers: 10,
    exp: null,
    supportExp: DateTime.utc(2027, 3, 1),
    instanceBinding: const InstanceBinding(
      boundInstanceId: '11111111-2222-4333-8444-555555555555',
    ),
    features: const <String, Object?>{
      'branding': true,
      'updatesChannel': 'stable',
    },
  );
}
