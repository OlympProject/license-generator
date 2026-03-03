class AppStateSnapshot {
  const AppStateSnapshot({
    required this.activeKid,
    required this.licenseCounters,
  });

  final String? activeKid;
  final Map<String, int> licenseCounters;

  factory AppStateSnapshot.empty() {
    return const AppStateSnapshot(
      activeKid: null,
      licenseCounters: <String, int>{},
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'activeKid': activeKid,
      'licenseCounters': licenseCounters,
    };
  }

  factory AppStateSnapshot.fromJson(Map<String, Object?> json) {
    return AppStateSnapshot(
      activeKid: json['activeKid'] as String?,
      licenseCounters: (json['licenseCounters'] as Map<Object?, Object?>? ??
              const <Object?, Object?>{})
          .map(
        (Object? key, Object? value) =>
            MapEntry<String, int>(key.toString(), (value as num).toInt()),
      ),
    );
  }

  AppStateSnapshot copyWith({
    String? activeKid,
    bool clearActiveKid = false,
    Map<String, int>? licenseCounters,
  }) {
    return AppStateSnapshot(
      activeKid: clearActiveKid ? null : (activeKid ?? this.activeKid),
      licenseCounters: licenseCounters ?? this.licenseCounters,
    );
  }
}

