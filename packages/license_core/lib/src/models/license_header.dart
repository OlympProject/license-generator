class LicenseHeader {
  const LicenseHeader({
    required this.kid,
    this.alg = 'EdDSA',
    this.typ = 'OLYMP-LICENSE',
    this.v = 1,
  });

  final String alg;
  final String kid;
  final String typ;
  final int v;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'alg': alg,
      'kid': kid,
      'typ': typ,
      'v': v,
    };
  }

  factory LicenseHeader.fromJson(Map<String, Object?> json) {
    return LicenseHeader(
      alg: json['alg'] as String? ?? 'EdDSA',
      kid: json['kid'] as String? ?? '',
      typ: json['typ'] as String? ?? 'OLYMP-LICENSE',
      v: (json['v'] as num?)?.toInt() ?? 1,
    );
  }
}

