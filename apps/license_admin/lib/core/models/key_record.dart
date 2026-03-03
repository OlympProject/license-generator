class KeyRecord {
  const KeyRecord({
    required this.kid,
    required this.algorithm,
    required this.privateKeySeed,
    required this.publicKey,
    required this.fingerprint,
    required this.createdAt,
  });

  final String kid;
  final String algorithm;
  final String privateKeySeed;
  final String publicKey;
  final String fingerprint;
  final DateTime createdAt;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'kid': kid,
      'algorithm': algorithm,
      'privateKeySeed': privateKeySeed,
      'publicKey': publicKey,
      'fingerprint': fingerprint,
      'createdAt': createdAt.toUtc().toIso8601String(),
    };
  }

  factory KeyRecord.fromJson(Map<String, Object?> json) {
    return KeyRecord(
      kid: json['kid'] as String,
      algorithm: json['algorithm'] as String? ?? 'Ed25519',
      privateKeySeed: json['privateKeySeed'] as String,
      publicKey: json['publicKey'] as String,
      fingerprint: json['fingerprint'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
    );
  }
}

