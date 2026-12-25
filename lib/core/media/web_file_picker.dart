import 'dart:convert';
import 'dart:typed_data';

import 'web_file_picker_stub.dart'
    if (dart.library.js_interop) 'web_file_picker_web.dart' as impl;

class PickedWebFile {
  const PickedWebFile({
    required this.fileName,
    required this.mimeType,
    required this.dataBase64,
    required this.byteLength,
  });

  final String fileName;
  final String mimeType;
  final String dataBase64;
  final int byteLength;

  bool get isPdf => mimeType == 'application/pdf';
}

/// Opens a browser file picker for a student profile photo, center-crops &
/// resizes to 256x256 JPEG, and returns a compact `data:image/jpeg;base64,...`
/// string (~15-35 KB). Returns null if cancelled or on non-web platforms.
Future<String?> pickWebAvatarDataUrl() => impl.pickWebAvatarDataUrl();

/// Opens a browser file picker for a bulletin attachment (PDF or Image, max
/// 700 KB). Throws [FormatException] with a clear message if too large or
/// unsupported; returns null if cancelled or on non-web platforms.
Future<PickedWebFile?> pickWebBulletinAttachment({int maxBytes = 700 * 1024}) =>
    impl.pickWebBulletinAttachment(maxBytes: maxBytes);

/// Safely decodes a `data:image/...;base64,...` URI or raw base64 string into
/// bytes, returning null on invalid input instead of throwing.
Uint8List? decodeBase64OrDataUrl(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  try {
    final trimmed = raw.trim();
    final commaIdx = trimmed.indexOf(',');
    final b64 = trimmed.startsWith('data:') && commaIdx > 0
        ? trimmed.substring(commaIdx + 1)
        : trimmed;
    final bytes = base64Decode(b64);
    return bytes.isEmpty ? null : bytes;
  } catch (_) {
    return null;
  }
}
