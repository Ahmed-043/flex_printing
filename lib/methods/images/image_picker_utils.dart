import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import 'image_compression_worker_stub.dart'
    if (dart.library.html) 'image_compression_worker_web.dart'
    as worker_compression;

/// Result record from [pickImageFile].
typedef PickedFile = ({String fileName, Uint8List bytes});

/// Opens the system file picker (single image at a time, no cropping).
/// Returns a [PickedFile] record with the file name and raw bytes, or null
/// if the user cancelled or an error occurred.
Future<PickedFile?> pickImageFile() async {
  try {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result == null) return null;
    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes == null) return null;
    return (fileName: file.name, bytes: bytes);
  } catch (e) {
    debugPrint('pickImageFile error: $e');
    return null;
  }
}

/// Compresses [imageBytes] using JPEG encoding to target 70KB to 180KB,
/// trying qualities (90%, 75%, 60%) and adaptive scaling when needed.
///
/// On web, compression is attempted in a dedicated Web Worker.
/// On non-web platforms, heavy decode/encode runs in a separate isolate via
/// [compute].
/// Returns null only on an unrecoverable error.
Future<Uint8List?> compressImageBytes(Uint8List imageBytes) async {
  if (kIsWeb) {
    try {
      final workerResult =
          await worker_compression.compressImageBytesInWorker(imageBytes);
      if (workerResult != null) return workerResult;
    } catch (e) {
      debugPrint('compressImageBytes web worker error: $e');
    }

    try {
      return _compressOnIsolate(imageBytes);
    } catch (e) {
      debugPrint('compressImageBytes web fallback error: $e');
      return null;
    }
  }

  try {
    return await compute(_compressOnIsolate, imageBytes);
  } catch (e) {
    debugPrint('compressImageBytes error: $e');
    return null;
  }
}

// Top-level function required by compute().
Uint8List? _compressOnIsolate(Uint8List bytes) {
  final length = bytes.lengthInBytes;
  if (length <= 180 * 1024 && length >= 70 * 1024) return bytes;
  if (length < 70 * 1024) return bytes;

  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;

  const scales = [1.0, 0.75, 0.5, 0.35];
  const qualities = [90, 75, 60];

  Uint8List? bestBytes;

  for (final scale in scales) {
    final targetWidth = (decoded.width * scale).round().clamp(1, decoded.width);
    final targetHeight = (decoded.height * scale).round().clamp(1, decoded.height);

    final resized = scale < 1.0
        ? img.copyResize(
            decoded,
            width: targetWidth,
            height: targetHeight,
            interpolation: img.Interpolation.average,
          )
        : decoded;

    for (final quality in qualities) {
      final encoded = Uint8List.fromList(img.encodeJpg(resized, quality: quality));
      bestBytes = encoded;
      if (encoded.lengthInBytes <= 180 * 1024) {
        return encoded;
      }
    }
  }

  return bestBytes ?? bytes;
}
