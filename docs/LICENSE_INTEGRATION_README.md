# Olymp License Integration README

Diese README ist die Integrationsvorlage fuer `OlympCustomer` und spaetere Produkte, die Olymp-Lizenzkeys offline verifizieren sollen.

Sie beschreibt verbindlich:

- wie die Zielsoftware eine lokale Instanz-ID bereitstellt
- wie ein Lizenzkey gespeichert und geprueft wird
- wie der Public Key eingebunden wird
- welche fachlichen Regeln bei der Laufzeitpruefung gelten

## Zielbild

Das Produkt laeuft beim Kunden self-hosted und verifiziert Lizenzkeys komplett offline.

Der Ablauf ist immer:

1. Das Produkt erzeugt oder kennt eine persistente `instanceId` als UUID.
2. Die Admin-Oberflaeche zeigt diese `instanceId` an.
3. Der Kunde sendet die `instanceId` an Olymp.
4. Olymp erzeugt mit dem lokalen License-Generator einen signierten Lizenzkey.
5. Der Kunde fuegt den Lizenzkey im Produkt ein.
6. Der Produktserver verifiziert den Key lokal mit dem eingebetteten oder konfigurierten Public Key.

Es gibt kein Call-Home, kein `bind_on_first_use` und kein optionales Binding.

## Harte Regeln

- `instanceBinding.mode` ist immer `"bound"`.
- `instanceBinding.boundInstanceId` ist immer erforderlich.
- Eine Lizenz ist nur auf genau der Instanz gueltig, fuer die sie ausgestellt wurde.
- `supportExp` darf nie die Grundfunktionalitaet sperren.
- `exp` sperrt das Produkt, wenn die Product Entitlements abgelaufen sind.
- `supportExp` steuert nur Support-/Update-Anspruch.

## Abhaengigkeit

Das Zielprojekt bindet das Shared Package `license_core` ein.

### Empfohlene Strategie

Fuer eure aktuelle Struktur mit getrennten lokalen Repos ist die beste Loesung:

1. Kurzfristig und lokal: `path`-Dependency auf das Nachbar-Repo
2. Mittelfristig im Team: eigenes Git-Dependency auf das `OlympLicenseGenerator`-Repo oder ein separates `license_core`-Repo

### Variante A: Lokale `path`-Dependency

Wenn `OlympCustomer` unter

```text
C:\Users\DerDe\source\repos\OlympSuite\Software\Customer
```

liegt und `license_core` unter

```text
C:\Users\DerDe\source\repos\OlympSuite\Software\OlympLicenseGenerator\packages\license_core
```

dann ist die relative Einbindung aus dem Root von `Customer`:

```yaml
dependencies:
  license_core:
    path: ../OlympLicenseGenerator/packages/license_core
```

Das funktioniert gut fuer lokale Entwicklung, solange beide Repos nebeneinander liegen.

Vorteile:

- schnell
- keine Paket-Publishing-Infrastruktur noetig
- Codeaenderungen im Core sind sofort im Zielprojekt sichtbar

Nachteile:

- setzt dieselbe Ordnerstruktur auf jedem Entwicklerrechner voraus
- fuer CI/CD und reproduzierbare Builds langfristig zu fragil

### Variante B: Git-Dependency

Fuer Teamnutzung und Build-Pipelines ist ein Git-Dependency sauberer.

Beispiel:

```yaml
dependencies:
  license_core:
    git:
      url: ssh://git@<euer-git-server>/OlympSuite/Software/OlympLicenseGenerator.git
      path: packages/license_core
      ref: main
```

Noch besser ist ein Tag oder Commit statt `main`, damit Builds reproduzierbar bleiben:

```yaml
dependencies:
  license_core:
    git:
      url: ssh://git@<euer-git-server>/OlympSuite/Software/OlympLicenseGenerator.git
      path: packages/license_core
      ref: v0.1.0
```

Vorteile:

- sauber fuer mehrere Entwickler
- sauber fuer CI/CD
- versionierbar und reproduzierbar

Nachteile:

- etwas mehr Pflege bei Releases und Versionen

### Variante C: Eigenes Repo nur fuer `license_core`

Falls `license_core` spaeter in mehrere Produkte eingebunden wird, ist das architektonisch die sauberste Dauerloesung:

- `OlympLicenseGenerator` bleibt Admin-App/Generator
- `license_core` zieht in ein eigenes Repo
- Generator und Zielprodukte haengen beide von `license_core` ab

Das lohnt sich vor allem, wenn:

- mehrere Produkte den Core nutzen
- die Core-API stabil bleiben soll
- ihr unabhaengige Release-Zyklen fuer Generator und Core wollt

### Empfehlung fuer euren Stand heute

Fuer `OlympCustomer` jetzt:

- lokal zuerst `path: ../OlympLicenseGenerator/packages/license_core`

Fuer spaeter:

- auf Git-Dependency umstellen

So bleibt der Start einfach, ohne euch spaeter in eine unpraktische Struktur zu zwingen.

## Was das Zielprojekt bereitstellen muss

Jedes Produkt, das Olymp-Lizenzen nutzt, braucht diese vier Dinge:

1. Eine persistente lokale `instanceId` als UUID.
2. Einen Speicherort fuer den vom Kunden eingefuegten Lizenzkey.
3. Den zum Produkt passenden Ed25519-Public-Key.
4. Einen zentralen Service, der die Lizenz prueft und den Laufzeitstatus fuer den Rest der Anwendung bereitstellt.

## Instanz-ID

Die `instanceId` ist die technische Identitaet einer Installation. Sie muss:

- einmalig pro Installation erzeugt werden
- stabil persistiert werden
- als UUID vorliegen
- fuer Admins sichtbar sein
- serverseitig fuer die Lizenzpruefung verfuegbar sein

Empfehlung:

- Die `instanceId` beim ersten Setup erzeugen.
- In der Produktdatenbank oder in einer lokalen Konfigurationsdatei persistieren.
- Nie automatisch neu erzeugen, solange dieselbe Installation weiterlebt.

Beispiel-Service:

```dart
abstract class InstanceIdProvider {
  Future<String> getInstanceId();
}
```

## Public Key Einbindung

Der Public Key kommt aus dem Olymp License Generator und wird in der Zielsoftware hinterlegt.

Es gibt zwei zulaessige Varianten:

1. Hardcoded im Produktcode.
2. Aus sicherer Produktkonfiguration geladen.

Fuer `OlympCustomer` ist hardcoded fuer den MVP ausreichend.

Beispiel:

```dart
import 'package:license_core/license_core.dart';

const String olympCustomerPublicKeyBase64Url = '<PUBLIC_KEY_BASE64URL>';

final publicKeyBytes = decodeBase64UrlNoPadding(olympCustomerPublicKeyBase64Url);
```

## Lizenz-Speicherung im Produkt

Das Produkt speichert den vom Kunden eingefuegten Lizenzkey als String.

Empfehlung:

- In der Produktdatenbank speichern
- Optional zusaetzlich im Secret-/Config-Store spiegeln
- Originalstring unveraendert speichern

Wichtig:

- Prefix `OLYMP-LIC-` darf gespeichert werden
- Das Core-Package akzeptiert Keys mit und ohne Prefix

Beispiel:

```dart
abstract class LicenseRepository {
  Future<String?> getStoredLicenseKey();
  Future<void> saveLicenseKey(String licenseKey);
}
```

## Zentrale Integrationsarchitektur

Im Produkt sollte es genau einen zentralen Lizenzservice geben.

Empfohlenes Interface:

```dart
import 'package:license_core/license_core.dart';

abstract class LicenseService {
  Future<VerifiedLicense?> getCurrentLicense();
  Future<VerifiedLicense> activate(String licenseKey);
  Future<VerifiedLicense?> refresh();
}
```

Aufgaben dieses Services:

- gespeicherten Lizenzkey laden
- `instanceId` laden
- Public Key laden
- Lizenz mit `license_core.verifyLicense(...)` pruefen
- Ergebnis cachen
- Status fuer API, UI und Module bereitstellen

## Verifikation

Die Verifikation ist immer serverseitig oder in der vertrauenswuerdigen Backend-Schicht auszufuehren, nicht nur im Frontend.

Beispiel:

```dart
import 'dart:typed_data';

import 'package:license_core/license_core.dart';

class OlympCustomerLicenseVerifier {
  OlympCustomerLicenseVerifier({
    required this.publicKey,
    required this.instanceIdProvider,
  });

  final Uint8List publicKey;
  final InstanceIdProvider instanceIdProvider;

  Future<VerifiedLicense> verify(String licenseKey) async {
    final String localInstanceId = await instanceIdProvider.getInstanceId();

    return verifyLicense(
      licenseKey: licenseKey,
      publicKey: publicKey,
      options: VerifyLicenseOptions(
        expectedIssuer: 'olympcustomer',
        localInstanceId: localInstanceId,
      ),
    );
  }
}
```

## Aktivierungs-Flow im Produkt

Empfohlener Ablauf fuer die Admin-Oberflaeche:

1. Admin sieht die lokale `instanceId`.
2. Admin fuegt den Lizenzkey ein.
3. Produkt prueft den Lizenzkey sofort.
4. Nur bei `overallValid == true` wird der Key gespeichert oder als aktiv markiert.
5. Die UI zeigt getrennt:
   - Lizenz gueltig/ungueltig
   - Product Expired
   - Support Expired
   - gebundene `instanceId`
   - `licenseId`
   - aktivierte Module

Empfehlung fuer das Speichern:

- Streng: erst validieren, dann speichern
- Nicht empfohlen: blind speichern und erst spaeter fehlschlagen

## Laufzeitverhalten

Die Anwendung soll nach erfolgreicher Aktivierung regelmaessig aus dem gespeicherten Key den effektiven Lizenzstatus ableiten.

Mindestens an diesen Stellen pruefen:

- beim Start des Servers
- beim Login in Admin-Flaechen
- vor Modulfreischaltung
- vor Update-/Support-Funktionen

## Fachliche Auswertung des Ergebnisses

`VerifiedLicense` ist die technische Quelle fuer die Laufzeitentscheidung.

Verbindliche Semantik:

- `overallValid == true`
  - Signatur ist gueltig
  - `iss` passt
  - `exp` ist nicht abgelaufen
  - Instance-Binding passt exakt
- `supportExpired == true`
  - Produkt bleibt lauffaehig
  - nur Support-/Update-Funktionen einschraenken
- `productExpired == true`
  - Produktlizenz ist abgelaufen
  - Produkt muss als ungueltig behandelt werden

## Mapping in Produkt-Features

Empfohlene zentrale Hilfsmethoden:

```dart
bool hasModule(VerifiedLicense license, String moduleKey) {
  final payload = license.payload;
  if (payload == null || !license.overallValid) {
    return false;
  }
  return payload.modules.contains(moduleKey);
}

bool allowsUnlimitedUsers(VerifiedLicense license) {
  final payload = license.payload;
  if (payload == null || !license.overallValid) {
    return false;
  }
  return payload.maxUsers == 0;
}

int? maxUsersLimit(VerifiedLicense license) {
  final payload = license.payload;
  if (payload == null || !license.overallValid) {
    return null;
  }
  return payload.maxUsers == 0 ? null : payload.maxUsers;
}
```

Empfohlene Regeln:

- `maxUsers == 0` bedeutet unlimited
- Module steuern Funktionspakete
- `features.branding` steuert Branding-Optionen
- `features.updatesChannel` steuert Sichtbarkeit/Erlaubnis von Update-Kanaelen

## Beispiel fuer Produkt-Gates

```dart
void enforceLicenseForModule(VerifiedLicense license, String moduleKey) {
  if (!license.overallValid) {
    throw StateError('No valid license available.');
  }

  final payload = license.payload!;
  if (!payload.modules.contains(moduleKey)) {
    throw StateError('Module $moduleKey is not licensed.');
  }
}
```

## Empfohlene API nach innen

Damit der Rest der Anwendung nicht direkt gegen `license_core` arbeitet, sollte das Produkt einen kleinen Adapter bereitstellen.

Beispiel:

```dart
class ProductLicenseSnapshot {
  ProductLicenseSnapshot({
    required this.isValid,
    required this.isSupportExpired,
    required this.customer,
    required this.licenseId,
    required this.modules,
    required this.maxUsers,
    required this.updatesChannel,
    required this.brandingEnabled,
  });

  final bool isValid;
  final bool isSupportExpired;
  final String? customer;
  final String? licenseId;
  final List<String> modules;
  final int? maxUsers;
  final String? updatesChannel;
  final bool brandingEnabled;
}
```

Die Anwendung konsumiert dann bevorzugt `ProductLicenseSnapshot` statt ueberall direkt `VerifiedLicense`.

## Fehlerfaelle, die das Produkt sauber behandeln muss

- kein Lizenzkey gespeichert
- Lizenzformat ungueltig
- unbekannter oder falscher Public Key
- Signatur ungueltig
- `iss` passt nicht zum Produkt
- `instanceId` passt nicht zur Installation
- `exp` ist abgelaufen
- `supportExp` ist abgelaufen

UI-Hinweis:

- technische Fehlermeldungen loggen
- dem Admin verstaendliche Meldungen anzeigen
- keine kryptografischen Interna nach aussen leaken, wenn das nicht noetig ist

## Was `OlympCustomer` konkret tun soll

Fuer `OlympCustomer` ist diese feste Konfiguration vorgesehen:

- `expectedIssuer = 'olympcustomer'`
- `instanceId` kommt aus der lokalen Serverinstallation
- Verifikation immer im Server-Backend
- Lizenzstatus wird an die Admin-UI ausgeliefert

Empfohlene Backend-Endpunkte:

- `GET /api/admin/license/status`
  - liefert aktuellen Lizenzstatus, Payload-Auszug und `instanceId`
- `POST /api/admin/license/activate`
  - nimmt einen Lizenzkey an, validiert ihn, speichert ihn bei Erfolg

Beispiel-Response fuer `status`:

```json
{
  "instanceId": "11111111-2222-4333-8444-555555555555",
  "hasLicense": true,
  "isValid": true,
  "supportExpired": false,
  "licenseId": "LIC-2026-000123",
  "customer": "Kundenteppich GmbH",
  "modules": ["inventory", "service_orders"],
  "maxUsers": 10,
  "features": {
    "branding": true,
    "updatesChannel": "stable"
  }
}
```

## Mehrprodukt-Strategie fuer spaetere Softwareprojekte

Fuer weitere Produkte bleibt das Integrationsmuster gleich. Pro Produkt aendern sich nur diese Werte:

- `expectedIssuer`
- eingebetteter Public Key
- optionaler Modulkatalog im Produkt

Empfehlung:

- Pro Produkt einen eigenen Public Key verwenden
- Pro Produkt einen eigenen `iss` verwenden
- Einen kleinen Produkt-Adapter bauen statt die Logik zu duplizieren

Beispiel:

```dart
class ProductLicenseConfig {
  const ProductLicenseConfig({
    required this.issuer,
    required this.publicKeyBase64Url,
  });

  final String issuer;
  final String publicKeyBase64Url;
}
```

## Sicherheitsregeln fuer Zielprojekte

- Niemals den Private Key in ein Zielprojekt einbauen
- Niemals Signierung im Kundenprodukt implementieren
- Verifikation immer gegen den Public Key
- Lizenzpruefung nicht nur im Client durchfuehren
- Die lokale `instanceId` vor Manipulation schuetzen
- Lizenzstatus zentral auswerten, nicht an vielen Stellen unterschiedlich

## Checkliste fuer die Integration

1. `license_core` als Abhaengigkeit einbinden.
2. Persistente `instanceId` als UUID bereitstellen.
3. Public Key hinterlegen.
4. Lizenz-Repository implementieren.
5. Zentralen `LicenseService` implementieren.
6. Admin-UI fuer Anzeigen von `instanceId`, Aktivierung und Status bauen.
7. Modul- und Seat-Gates an den zentralen Lizenzstatus anschliessen.
8. `supportExp` nur fuer Support/Updates verwenden.
9. Tests fuer gueltige, abgelaufene und falsch gebundene Lizenzen schreiben.

## Testfaelle fuer Zielprojekte

Mindestens diese Integrationsfaelle abdecken:

- gueltiger Lizenzkey fuer passende `instanceId`
- Lizenz mit anderer `instanceId`
- manipuliertes Payload
- falscher Public Key
- falscher `iss`
- abgelaufenes `exp`
- abgelaufenes `supportExp`
- `maxUsers == 0`
- Modul vorhanden
- Modul nicht vorhanden

## Codex-Hinweis

Wenn Codex spaeter in einem Zielprojekt die Lizenzintegration erweitern oder reparieren soll, ist die erwartete technische Richtung:

- `license_core` fuer Parsing und Verifikation verwenden
- Verifikation serverseitig oder in vertrauenswuerdiger Backend-Logik ausfuehren
- `expectedIssuer` produktspezifisch setzen
- lokale `instanceId` strikt gegen `payload.instanceBinding.boundInstanceId` vergleichen
- `supportExp` nie als Vollsperre behandeln
- Produkt-spezifische Gates ueber einen zentralen Lizenzservice kapseln
