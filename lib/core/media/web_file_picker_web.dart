import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

// ignore: depend_on_referenced_packages
import 'package:web/web.dart' as web;

import 'web_file_picker.dart';

Future<web.File?> _pickSingleFile(String accept) {
  final completer = Completer<web.File?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = accept;

  input.addEventListener(
    'change',
    ((web.Event _) {
      if (!completer.isCompleted) {
        final files = input.files;
        completer.complete(
          files != null && files.length > 0 ? files.item(0) : null,
        );
      }
    }).toJS,
  );

  input.addEventListener(
    'cancel',
    ((web.Event _) {
      if (!completer.isCompleted) completer.complete(null);
    }).toJS,
  );

  input.click();
  return completer.future;
}

Future<String?> _readAsDataUrl(web.File file) {
  final completer = Completer<String?>();
  final reader = web.FileReader();
  reader.addEventListener(
    'loadend',
    ((web.Event _) {
      if (!completer.isCompleted) {
        final result = reader.result;
        completer.complete(result?.dartify() as String?);
      }
    }).toJS,
  );
  reader.addEventListener(
    'error',
    ((web.Event _) {
      if (!completer.isCompleted) completer.complete(null);
    }).toJS,
  );
  reader.readAsDataURL(file);
  return completer.future;
}

Future<Uint8List?> _readAsBytes(web.File file) {
  final completer = Completer<Uint8List?>();
  final reader = web.FileReader();
  reader.addEventListener(
    'loadend',
    ((web.Event _) {
      if (!completer.isCompleted) {
        final result = reader.result;
        if (result != null && result.isA<JSArrayBuffer>()) {
          completer.complete((result as JSArrayBuffer).toDart.asUint8List());
        } else {
          completer.complete(null);
        }
      }
    }).toJS,
  );
  reader.addEventListener(
    'error',
    ((web.Event _) {
      if (!completer.isCompleted) completer.complete(null);
    }).toJS,
  );
  reader.readAsArrayBuffer(file);
  return completer.future;
}

Future<String?> pickWebAvatarDataUrl() async {
  final file = await _pickSingleFile('image/jpeg,image/png,image/webp');
  if (file == null) return null;

  final dataUrl = await _readAsDataUrl(file);
  if (dataUrl == null || dataUrl.isEmpty) return null;

  final completer = Completer<String?>();
  final img = web.HTMLImageElement();
  img.addEventListener(
    'load',
    ((web.Event _) {
      if (completer.isCompleted) return;
      const targetSize = 256;
      final canvas = web.HTMLCanvasElement()
        ..width = targetSize
        ..height = targetSize;
      final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
      if (ctx == null) {
        completer.complete(dataUrl);
        return;
      }
      final w = img.naturalWidth.toDouble();
      final h = img.naturalHeight.toDouble();
      final side = w < h ? w : h;
      final sx = (w - side) / 2;
      final sy = (h - side) / 2;
      ctx.drawImage(
        img,
        sx,
        sy,
        side,
        side,
        0,
        0,
        targetSize.toDouble(),
        targetSize.toDouble(),
      );
      final compressed = canvas.toDataURL('image/jpeg', 0.82.toJS);
      completer.complete(compressed);
    }).toJS,
  );
  img.addEventListener(
    'error',
    ((web.Event _) {
      if (!completer.isCompleted) completer.complete(null);
    }).toJS,
  );
  img.src = dataUrl;
  return completer.future;
}

Future<PickedWebFile?> pickWebBulletinAttachment({
  int maxBytes = 700 * 1024,
}) async {
  final file = await _pickSingleFile(
    'application/pdf,image/jpeg,image/png,image/webp',
  );
  if (file == null) return null;

  final mime = _normalizeMime(file.type, file.name);
  if (mime == null) {
    throw const FormatException(
      'Unsupported file type. Please choose a PDF, JPG, PNG, or WebP file.',
    );
  }
  if (file.size > maxBytes) {
    throw FormatException(
      'File is too large (${(file.size / 1024).round()} KB). Max upload size is ${(maxBytes / 1024).round()} KB — use External URL for larger PDFs.',
    );
  }
  final bytes = await _readAsBytes(file);
  if (bytes == null || bytes.isEmpty) return null;

  return PickedWebFile(
    fileName: file.name,
    mimeType: mime,
    dataBase64: base64Encode(bytes),
    byteLength: bytes.length,
  );
}

String? _normalizeMime(String rawType, String fileName) {
  final lower = rawType.trim().toLowerCase();
  if (lower == 'application/pdf' ||
      lower == 'image/jpeg' ||
      lower == 'image/png' ||
      lower == 'image/webp') {
    return lower;
  }
  final nameLower = fileName.toLowerCase();
  if (nameLower.endsWith('.pdf')) return 'application/pdf';
  if (nameLower.endsWith('.jpg') || nameLower.endsWith('.jpeg')) {
    return 'image/jpeg';
  }
  if (nameLower.endsWith('.png')) return 'image/png';
  if (nameLower.endsWith('.webp')) return 'image/webp';
  return null;
}
