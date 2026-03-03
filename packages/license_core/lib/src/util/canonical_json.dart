import 'dart:convert';

String canonicalizeLicenseJson(Object? jsonLike) {
  return _canonicalize(jsonLike);
}

String _canonicalize(Object? value) {
  if (value == null) {
    return 'null';
  }

  if (value is String || value is num || value is bool) {
    return jsonEncode(value);
  }

  if (value is List<Object?>) {
    return '[${value.map(_canonicalize).join(',')}]';
  }

  if (value is List) {
    return '[${value.map(_canonicalize).join(',')}]';
  }

  if (value is Map) {
    final Map<String, Object?> normalized = <String, Object?>{};
    for (final MapEntry<dynamic, dynamic> entry in value.entries) {
      normalized[entry.key.toString()] = entry.value;
    }

    final List<String> keys = normalized.keys.toList()..sort();
    final Iterable<String> entries = keys.map(
      (String key) => '${jsonEncode(key)}:${_canonicalize(normalized[key])}',
    );
    return '{${entries.join(',')}}';
  }

  throw ArgumentError('Unsupported JSON value type: ${value.runtimeType}');
}

