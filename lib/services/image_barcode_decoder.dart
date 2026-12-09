import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:zxing2/qrcode.dart';

/// Decodes a QR code from a static image — the web-only fallback for
/// live camera scanning, which needs getUserMedia/HTTPS (see
/// WebImageScannerScreen). QR-only: zxing2 (the only pure-Dart,
/// web-compatible decoder available) does not support 1D/barcode
/// formats (e.g. Code128).
class ImageBarcodeDecoder {
  /// Returns the decoded text, or null if no QR code could be found in
  /// the image (not a crash — a normal "unreadable photo" outcome).
  Future<String?> decode(Uint8List imageBytes) async {
    // Caps resolution: a full-size phone photo (e.g. 4000x3000) is slow
    // and memory-heavy to convert to a pixel-by-pixel array in pure
    // Dart. instantiateImageCodec downsamples during decode itself,
    // which is far cheaper than decoding full-size then shrinking.
    final codec = await ui.instantiateImageCodec(imageBytes, targetWidth: 1600);
    final frame = await codec.getNextFrame();
    final image = frame.image;

    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (byteData == null) return null;

    final pixels = _rgbaToArgbInt32(byteData, image.width, image.height);
    final source = RGBLuminanceSource(image.width, image.height, pixels);
    final bitmap = BinaryBitmap(GlobalHistogramBinarizer(source));

    try {
      return QRCodeReader().decode(bitmap).text;
    } on ReaderException {
      // Covers NotFoundException/FormatReaderException/ChecksumException
      // — every "couldn't decode this image" case zxing2 can throw.
      return null;
    }
  }

  // zxing2's RGBLuminanceSource expects one 0xAARRGGBB int per pixel;
  // dart:ui's rawRgba gives four bytes per pixel in R,G,B,A order —
  // repack one into the other (alpha is irrelevant to luminance, forced
  // fully opaque).
  Int32List _rgbaToArgbInt32(ByteData rgba, int width, int height) {
    final pixelCount = width * height;
    final out = Int32List(pixelCount);
    for (var i = 0; i < pixelCount; i++) {
      final offset = i * 4;
      final r = rgba.getUint8(offset);
      final g = rgba.getUint8(offset + 1);
      final b = rgba.getUint8(offset + 2);
      out[i] = (0xFF << 24) | (r << 16) | (g << 8) | b;
    }
    return out;
  }
}
