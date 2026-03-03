import 'package:license_core/license_core.dart';

class LicenseDraft {
  const LicenseDraft({
    required this.iss,
    required this.customer,
    required this.instanceId,
    required this.modules,
    required this.maxUsers,
    required this.lifetime,
    required this.exp,
    required this.supportLifetime,
    required this.supportExp,
    required this.branding,
    required this.updatesChannel,
  });

  final String iss;
  final String customer;
  final String instanceId;
  final List<String> modules;
  final int maxUsers;
  final bool lifetime;
  final DateTime? exp;
  final bool supportLifetime;
  final DateTime? supportExp;
  final bool branding;
  final String updatesChannel;

  LicensePayload toPayload({required String licenseId}) {
    return LicensePayload(
      iss: iss,
      licenseId: licenseId,
      customer: customer.trim(),
      modules: List<String>.from(modules),
      maxUsers: maxUsers,
      exp: lifetime ? null : exp?.toUtc(),
      supportExp: supportLifetime ? null : supportExp?.toUtc(),
      instanceBinding: InstanceBinding(boundInstanceId: instanceId.trim()),
      features: <String, Object?>{
        'branding': branding,
        'updatesChannel': updatesChannel,
      },
    );
  }
}

