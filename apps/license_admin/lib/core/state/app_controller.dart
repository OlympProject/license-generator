import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:license_core/license_core.dart';

import '../models/app_state_snapshot.dart';
import '../models/key_record.dart';
import '../models/license_draft.dart';
import '../models/license_generation_result.dart';
import '../services/export_service.dart';
import '../services/local_storage_service.dart';

class AppController extends ChangeNotifier {
  AppController({
    LocalStorageService? storageService,
    ExportService? exportService,
  })  : _storageService = storageService ?? LocalStorageService(),
        _exportService = exportService ?? ExportService();

  final LocalStorageService _storageService;
  final ExportService _exportService;

  static const String defaultIssuer = 'olympcustomer';

  bool isLoading = false;
  int selectedScreenIndex = 0;
  String? statusMessage;
  String? errorMessage;
  AppStateSnapshot _snapshot = AppStateSnapshot.empty();
  List<KeyRecord> _keys = <KeyRecord>[];
  LicenseGenerationResult? lastGeneratedLicense;
  VerifiedLicense? lastVerificationResult;

  List<KeyRecord> get keys => List<KeyRecord>.unmodifiable(_keys);

  KeyRecord? get activeKey {
    final String? activeKid = _snapshot.activeKid;
    if (activeKid == null) {
      return null;
    }

    for (final KeyRecord key in _keys) {
      if (key.kid == activeKid) {
        return key;
      }
    }
    return null;
  }

  Future<void> initialize() async {
    isLoading = true;
    notifyListeners();
    try {
      _keys = await _storageService.loadKeys();
      _snapshot = await _storageService.loadAppState();
      if (_snapshot.activeKid == null && _keys.isNotEmpty) {
        _snapshot = _snapshot.copyWith(activeKid: _keys.first.kid);
        await _storageService.saveAppState(_snapshot);
      }
      statusMessage = 'Loaded ${_keys.length} key(s).';
      errorMessage = null;
    } on Object catch (error) {
      errorMessage = 'Initialization failed: $error';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void selectScreen(int index) {
    selectedScreenIndex = index;
    notifyListeners();
  }

  String previewNextLicenseId({DateTime? now}) {
    final DateTime timestamp = (now ?? DateTime.now()).toUtc();
    final String year = timestamp.year.toString();
    final int nextValue = (_snapshot.licenseCounters[year] ?? 0) + 1;
    return 'LIC-$year-${nextValue.toString().padLeft(6, '0')}';
  }

  Future<void> generateKeyPair() async {
    try {
      final Ed25519KeyMaterial material = await generateEd25519KeyMaterial();
      final KeyRecord record = _buildKeyRecord(
        privateKeySeed: material.privateKeySeedBase64Url,
        publicKey: material.publicKeyBase64Url,
      );
      if (_keys.any((KeyRecord key) => key.fingerprint == record.fingerprint)) {
        throw StateError('A key with the same fingerprint already exists.');
      }

      await _storageService.saveKey(record);
      _keys = await _storageService.loadKeys();
      _snapshot = _snapshot.copyWith(activeKid: record.kid);
      await _storageService.saveAppState(_snapshot);
      statusMessage = 'Generated new key ${record.kid}.';
      errorMessage = null;
    } on Object catch (error) {
      errorMessage = 'Key generation failed: $error';
    }
    notifyListeners();
  }

  Future<void> importPrivateKeySeed(String rawSeed) async {
    try {
      final String trimmed = rawSeed.trim();
      final Uint8List seed = decodeBase64UrlNoPadding(trimmed);
      if (seed.length != ed25519SeedLength) {
        throw const FormatException('Private key seed must be 32 bytes long.');
      }
      final Uint8List publicKey = await deriveEd25519PublicKey(seed);
      final KeyRecord record = _buildKeyRecord(
        privateKeySeed: trimmed,
        publicKey: encodeBase64UrlNoPadding(publicKey),
      );
      if (_keys.any((KeyRecord key) => key.fingerprint == record.fingerprint)) {
        throw StateError('A key with the same fingerprint already exists.');
      }

      await _storageService.saveKey(record);
      _keys = await _storageService.loadKeys();
      _snapshot = _snapshot.copyWith(activeKid: record.kid);
      await _storageService.saveAppState(_snapshot);
      statusMessage = 'Imported key ${record.kid}.';
      errorMessage = null;
    } on Object catch (error) {
      errorMessage = 'Key import failed: $error';
    }
    notifyListeners();
  }

  Future<void> selectActiveKid(String kid) async {
    _snapshot = _snapshot.copyWith(activeKid: kid);
    await _storageService.saveAppState(_snapshot);
    statusMessage = 'Active key switched to $kid.';
    errorMessage = null;
    notifyListeners();
  }

  Future<void> copyActivePublicKey() async {
    final KeyRecord? key = activeKey;
    if (key == null) {
      errorMessage = 'No active key available.';
      notifyListeners();
      return;
    }

    await Clipboard.setData(ClipboardData(text: key.publicKey));
    statusMessage = 'Public key copied to clipboard.';
    errorMessage = null;
    notifyListeners();
  }

  Future<void> exportActivePublicKey() async {
    final KeyRecord? key = activeKey;
    if (key == null) {
      errorMessage = 'No active key available.';
      notifyListeners();
      return;
    }

    try {
      final String? path = await _exportService.exportText(
        suggestedName: '${key.kid}.pub.txt',
        contents: key.publicKey,
      );
      if (path != null) {
        statusMessage = 'Public key exported to $path.';
        errorMessage = null;
      }
    } on Object catch (error) {
      errorMessage = 'Public key export failed: $error';
    }
    notifyListeners();
  }

  Future<void> generateLicense(LicenseDraft draft) async {
    final KeyRecord? key = activeKey;
    if (key == null) {
      errorMessage = 'No active key selected.';
      notifyListeners();
      return;
    }

    try {
      final String licenseId = previewNextLicenseId();
      final LicensePayload payload = draft.toPayload(licenseId: licenseId);
      validateLicensePayload(payload);
      final LicenseHeader header = LicenseHeader(kid: key.kid);
      final String licenseKey = await generateLicenseKey(
        header: header,
        payload: payload,
        privateKeySeed: decodeBase64UrlNoPadding(key.privateKeySeed),
      );
      lastGeneratedLicense = LicenseGenerationResult(
        licenseKey: licenseKey,
        prefixedLicenseKey: '$olympLicensePrefix$licenseKey',
        header: header,
        payload: payload,
      );
      await _commitLicenseId(licenseId);
      statusMessage = 'License $licenseId generated.';
      errorMessage = null;
    } on Object catch (error) {
      errorMessage = 'License generation failed: $error';
    }
    notifyListeners();
  }

  Future<void> copyGeneratedLicense() async {
    final LicenseGenerationResult? result = lastGeneratedLicense;
    if (result == null) {
      errorMessage = 'No generated license available.';
      notifyListeners();
      return;
    }

    await Clipboard.setData(ClipboardData(text: result.prefixedLicenseKey));
    statusMessage = 'License key copied to clipboard.';
    errorMessage = null;
    notifyListeners();
  }

  Future<void> exportGeneratedLicense() async {
    final LicenseGenerationResult? result = lastGeneratedLicense;
    if (result == null) {
      errorMessage = 'No generated license available.';
      notifyListeners();
      return;
    }

    try {
      final String? path = await _exportService.exportText(
        suggestedName: '${result.payload.licenseId}.txt',
        contents: result.prefixedLicenseKey,
      );
      if (path != null) {
        statusMessage = 'License key exported to $path.';
        errorMessage = null;
      }
    } on Object catch (error) {
      errorMessage = 'License export failed: $error';
    }
    notifyListeners();
  }

  Future<void> exportGeneratedPayload() async {
    final LicenseGenerationResult? result = lastGeneratedLicense;
    if (result == null) {
      errorMessage = 'No generated payload available.';
      notifyListeners();
      return;
    }

    try {
      final String? path = await _exportService.exportText(
        suggestedName: '${result.payload.licenseId}.json',
        contents: const JsonEncoder.withIndent('  ')
            .convert(result.payload.toJson()),
      );
      if (path != null) {
        statusMessage = 'Payload exported to $path.';
        errorMessage = null;
      }
    } on Object catch (error) {
      errorMessage = 'Payload export failed: $error';
    }
    notifyListeners();
  }

  Future<void> verifyLicenseKey({
    required String licenseKey,
    required String localInstanceId,
    String? selectedKid,
  }) async {
    try {
      final LicenseHeader header = parseLicenseHeader(licenseKey);
      final String kid = selectedKid?.trim().isNotEmpty == true
          ? selectedKid!.trim()
          : header.kid;
      final KeyRecord? key = _findKeyByKid(kid);
      if (key == null) {
        throw StateError('Unknown kid $kid. No local public key available.');
      }

      lastVerificationResult = await verifyLicense(
        licenseKey: licenseKey,
        publicKey: decodeBase64UrlNoPadding(key.publicKey),
        options: VerifyLicenseOptions(
          expectedIssuer: defaultIssuer,
          localInstanceId: localInstanceId.trim(),
        ),
      );
      statusMessage = 'License verification completed.';
      errorMessage = null;
    } on Object catch (error) {
      errorMessage = 'License verification failed: $error';
      lastVerificationResult = null;
    }
    notifyListeners();
  }

  KeyRecord? _findKeyByKid(String kid) {
    for (final KeyRecord key in _keys) {
      if (key.kid == kid) {
        return key;
      }
    }
    return null;
  }

  KeyRecord _buildKeyRecord({
    required String privateKeySeed,
    required String publicKey,
  }) {
    final String fingerprint = sha256
        .convert(decodeBase64UrlNoPadding(publicKey))
        .toString();
    final String kid = 'ed25519-${fingerprint.substring(0, 12)}';
    return KeyRecord(
      kid: kid,
      algorithm: 'Ed25519',
      privateKeySeed: privateKeySeed,
      publicKey: publicKey,
      fingerprint: fingerprint,
      createdAt: DateTime.now().toUtc(),
    );
  }

  Future<void> _commitLicenseId(String licenseId) async {
    final String year = licenseId.split('-')[1];
    final Map<String, int> counters =
        Map<String, int>.from(_snapshot.licenseCounters);
    counters[year] = int.parse(licenseId.split('-')[2]);
    _snapshot = _snapshot.copyWith(licenseCounters: counters);
    await _storageService.saveAppState(_snapshot);
  }
}
