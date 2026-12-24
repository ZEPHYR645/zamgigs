import 'package:blurhash_dart/blurhash_dart.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Makes a small BlurHash string from encoded photo bytes (JPEG, PNG, WebP...).
/// Returns an empty string when the photo cannot be read.
Future<String> computeImageBlurHash(Uint8List bytes) async {
  if (bytes.isEmpty) return '';
  try {
    return await compute(_encodeBlurHash, bytes);
  } catch (_) {
    return '';
  }
}

String _encodeBlurHash(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return '';
  final preview = decoded.width >= decoded.height
      ? img.copyResize(decoded, width: 32)
      : img.copyResize(decoded, height: 32);
  return BlurHash.encode(preview, numCompX: 4, numCompY: 3).hash;
}
