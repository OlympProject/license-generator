class InstanceBinding {
  const InstanceBinding({
    this.mode = 'bound',
    required this.boundInstanceId,
  });

  final String mode;
  final String boundInstanceId;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'mode': mode,
      'boundInstanceId': boundInstanceId,
    };
  }

  factory InstanceBinding.fromJson(Map<String, Object?> json) {
    return InstanceBinding(
      mode: json['mode'] as String? ?? 'bound',
      boundInstanceId: json['boundInstanceId'] as String? ?? '',
    );
  }
}

class LicensePayload {
  const LicensePayload({
    required this.iss,
    required this.licenseId,
    required this.customer,
    required this.modules,
    required this.maxUsers,
    required this.exp,
    required this.supportExp,
    required this.instanceBinding,
    required this.features,
  });

  final String iss;
  final String licenseId;
  final String customer;
  final List<String> modules;
  final int maxUsers;
  final DateTime? exp;
  final DateTime? supportExp;
  final InstanceBinding instanceBinding;
  final Map<String, Object?> features;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'customer': customer,
      'exp': exp?.toUtc().toIso8601String(),
      'features': Map<String, Object?>.from(features),
      'instanceBinding': instanceBinding.toJson(),
      'iss': iss,
      'licenseId': licenseId,
      'maxUsers': maxUsers,
      'modules': List<String>.from(modules),
      'supportExp': supportExp?.toUtc().toIso8601String(),
    };
  }

  factory LicensePayload.fromJson(Map<String, Object?> json) {
    return LicensePayload(
      iss: json['iss'] as String? ?? '',
      licenseId: json['licenseId'] as String? ?? '',
      customer: json['customer'] as String? ?? '',
      modules: ((json['modules'] as List<Object?>?) ?? const <Object?>[])
          .map((Object? value) => value.toString())
          .toList(growable: false),
      maxUsers: (json['maxUsers'] as num?)?.toInt() ?? 0,
      exp: _parseDateTime(json['exp']),
      supportExp: _parseDateTime(json['supportExp']),
      instanceBinding: InstanceBinding.fromJson(
        Map<String, Object?>.from(
          json['instanceBinding'] as Map<Object?, Object?>? ??
              const <Object?, Object?>{},
        ),
      ),
      features: Map<String, Object?>.from(
        json['features'] as Map<Object?, Object?>? ?? const <Object?, Object?>{},
      ),
    );
  }

  static DateTime? _parseDateTime(Object? value) {
    if (value == null) {
      return null;
    }

    return DateTime.parse(value as String).toUtc();
  }
}

