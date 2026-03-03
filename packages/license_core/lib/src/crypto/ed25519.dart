import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../codec/base64url.dart';

const int ed25519SeedLength = 32;
const int ed25519PublicKeyLength = 32;

final Ed25519 _ed25519 = Ed25519();

class Ed25519KeyMaterial {
  const Ed25519KeyMaterial({
    required this.privateKeySeed,
    required this.publicKey,
  });

  final Uint8List privateKeySeed;
  final Uint8List publicKey;

  String get privateKeySeedBase64Url =>
      encodeBase64UrlNoPadding(privateKeySeed);

  String get publicKeyBase64Url => encodeBase64UrlNoPadding(publicKey);
}

Future<Ed25519KeyMaterial> generateEd25519KeyMaterial() async {
  final Random random = Random.secure();
  final Uint8List seed = Uint8List.fromList(
    List<int>.generate(ed25519SeedLength, (_) => random.nextInt(256)),
  );
  final Uint8List publicKey = await deriveEd25519PublicKey(seed);
  return Ed25519KeyMaterial(privateKeySeed: seed, publicKey: publicKey);
}

Future<Uint8List> deriveEd25519PublicKey(Uint8List privateKeySeed) async {
  _validateSeed(privateKeySeed);
  final SimpleKeyPair keyPair = await _ed25519.newKeyPairFromSeed(privateKeySeed);
  final SimplePublicKey publicKey = await keyPair.extractPublicKey();
  return Uint8List.fromList(publicKey.bytes);
}

Future<Uint8List> signEd25519({
  required List<int> message,
  required Uint8List privateKeySeed,
}) async {
  _validateSeed(privateKeySeed);
  final SimpleKeyPair keyPair = await _ed25519.newKeyPairFromSeed(privateKeySeed);
  final Signature signature = await _ed25519.sign(
    message,
    keyPair: keyPair,
  );
  return Uint8List.fromList(signature.bytes);
}

Future<bool> verifyEd25519Signature({
  required List<int> message,
  required Uint8List signature,
  required Uint8List publicKey,
}) async {
  if (publicKey.length != ed25519PublicKeyLength) {
    throw ArgumentError.value(
      publicKey.length,
      'publicKey.length',
      'Ed25519 public keys must be 32 bytes long.',
    );
  }

  return _ed25519.verify(
    message,
    signature: Signature(
      signature,
      publicKey: SimplePublicKey(publicKey, type: KeyPairType.ed25519),
    ),
  );
}

void _validateSeed(Uint8List privateKeySeed) {
  if (privateKeySeed.length != ed25519SeedLength) {
    throw ArgumentError.value(
      privateKeySeed.length,
      'privateKeySeed.length',
      'Ed25519 private key seeds must be 32 bytes long.',
    );
  }
}
