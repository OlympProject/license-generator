import 'dart:convert';
import 'dart:typed_data';

String encodeBase64UrlNoPadding(List<int> bytes) {
  return base64Url.encode(bytes).replaceAll('=', '');
}

Uint8List decodeBase64UrlNoPadding(String value) {
  final String normalized = value.trim();
  if (normalized.isEmpty) {
    throw const FormatException('Base64URL value must not be empty.');
  }

  final int padding = (4 - normalized.length % 4) % 4;
  final String padded = '$normalized${'=' * padding}';

  try {
    return Uint8List.fromList(base64Url.decode(padded));
  } on FormatException catch (error) {
    throw FormatException('Invalid Base64URL value: ${error.message}');
  }
}

