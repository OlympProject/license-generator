# OlympLicense Generator

Offline License-Generator als Flutter/Dart-Monorepo fuer Olymp. Das Repo enthaelt:

- `packages/license_core`: Shared Core fuer Payload-Modell, deterministische JSON-Serialisierung, Base64URL, Ed25519 Sign/Verify und strukturierte Lizenzpruefung.
- `apps/license_admin`: lokale Desktop-Admin-App fuer Key-Management, Lizenz-Erzeugung und Lizenz-Verifikation.

## Sicherheitsmodell

- Lizenzen sind immer an eine konkrete Kundeninstanz gebunden.
- `instanceBinding.mode` ist immer `"bound"`.
- `instanceBinding.boundInstanceId` ist immer erforderlich.
- Es gibt kein `bind_on_first_use` und kein optionales Binding.
- Der Self-hosted Server des Kunden verifiziert offline nur mit dem Public Key.
- Private Keys liegen nur lokal unter `.secrets/` und duerfen nie committed werden.

## Monorepo-Struktur

```text
/
  .gitignore
  README.md
  apps/
    license_admin/
  packages/
    license_core/
  .secrets/
    keys/
    license_admin_state.json
```

Integrationsvorlage fuer Zielprodukte:

- [docs/LICENSE_INTEGRATION_README.md](c:\Users\DerDe\source\repos\OlympSuite\Software\OlympLicenseGenerator\docs\LICENSE_INTEGRATION_README.md)

## Voraussetzungen

- Flutter SDK mit Desktop-Support
- Dart SDK
- Windows-Desktop ist der primaere MVP-Zielpfad

Beispiel fuer die lokale Vorbereitung:

```powershell
flutter config --enable-windows-desktop
flutter doctor
```

## Setup

Dependencies installieren:

```powershell
dart pub get --directory packages/license_core
flutter pub get --directory apps/license_admin
```


## App starten

```powershell
flutter run -d windows --project-dir apps/license_admin
cd .\apps\license_admin\ ; flutter run -d windows
```

## Key Management

Screen `Keys` unterstuetzt:

- neues Ed25519-Keypair erzeugen
- existierenden Raw-Base64URL-Seed importieren
- aktiven `kid` waehlen
- Public Key kopieren oder als `.pub.txt` exportieren
- Fingerprint und Erstellungszeit lokaler Keys anzeigen

Persistenz:

- Key-Dateien: `.secrets/keys/<kid>.json`
- App-State: `.secrets/license_admin_state.json`

Beispiel Key-Datei:

```json
{
  "kid": "ed25519-abc123def456",
  "algorithm": "Ed25519",
  "privateKeySeed": "<base64url>",
  "publicKey": "<base64url>",
  "fingerprint": "<hex>",
  "createdAt": "2026-03-03T12:00:00Z"
}
```

## Lizenzen erzeugen

Der Create-Screen erzwingt immer pre-bound Lizenzen:

- Product: aktuell `olympcustomer`
- `licenseId`: automatisch `LIC-YYYY-######`
- `instanceId`: UUID, erforderlich
- `maxUsers`: `0` bedeutet unlimited
- `exp = null` bedeutet Lifetime
- `supportExp = null` bedeutet unbegrenzter Support
- `features.branding`: bool
- `features.updatesChannel`: `stable|beta|dev`

Lizenz-IDs werden lokal pro Jahr hochgezaehlt und in `.secrets/license_admin_state.json` gespeichert.

## Compact License Key Format

Header:

```json
{
  "alg": "EdDSA",
  "kid": "<key-id>",
  "typ": "OLYMP-LICENSE",
  "v": 1
}
```

Signierung:

```text
signingInput = base64url(headerJson) + "." + base64url(payloadJson)
signature = Ed25519(signingInput, privateKey)
licenseKey = <b64header>.<b64payload>.<b64signature>
```

Optional darf der Key mit Prefix verteilt werden:

```text
OLYMP-LIC-<b64header>.<b64payload>.<b64signature>
```

Base64URL ist immer ohne Padding.

## Beispiel-Payload

```json
{
  "iss": "olympcustomer",
  "licenseId": "LIC-2026-000123",
  "customer": "Kundenteppich GmbH",
  "modules": ["inventory", "service_orders", "email_service"],
  "maxUsers": 10,
  "exp": null,
  "supportExp": "2027-03-01T00:00:00.000Z",
  "instanceBinding": {
    "mode": "bound",
    "boundInstanceId": "11111111-2222-4333-8444-555555555555"
  },
  "features": {
    "branding": true,
    "updatesChannel": "stable"
  }
}
```

## Verifikation im Kundenserver

Der Kundenserver braucht nur den Public Key und die lokale `instanceId`.

Beispiel-Pseudocode:

```dart
final VerifiedLicense result = await verifyLicense(
  licenseKey: pastedLicenseKey,
  publicKey: configuredPublicKeyBytes,
  options: VerifyLicenseOptions(
    expectedIssuer: 'olympcustomer',
    localInstanceId: localInstanceId,
  ),
);

if (!result.overallValid) {
  throw Exception('License invalid: ${result.errors.join(", ")}');
}

if (result.supportExpired) {
  // Support/Update entitlement ist abgelaufen, Produkt darf weiterlaufen.
}
```

Die Verifikation prueft:

1. Header/Payload parsebar
2. Ed25519-Signatur gueltig
3. `iss` passt zum erwarteten Produkt
4. `exp` nicht abgelaufen
5. `instanceBinding.mode == "bound"`
6. `boundInstanceId == lokale instanceId`

## Tests

Core-Tests:

```powershell
dart test packages/license_core
```

Flutter-App-Tests:

```powershell
flutter test apps/license_admin
```

## Bekannte MVP-Grenzen

- Private Keys werden lokal als Raw-Base64URL-Seed gespeichert, nicht als PEM/PKCS8.
- Der Produktkatalog ist im MVP auf `olympcustomer` begrenzt.
- Der Modulkatalog ist im MVP auf `inventory`, `service_orders`, `email_service` begrenzt.
- Es gibt kein Backend, keine Cloud-Synchronisierung und keine Hardware-gesicherte Schluesselablage.
