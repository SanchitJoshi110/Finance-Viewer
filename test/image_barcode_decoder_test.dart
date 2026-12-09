import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiproviewer/services/image_barcode_decoder.dart';
import 'package:zxing2/qrcode.dart';

// Renders a real QR code (encoded by the same zxing2 library the decoder
// uses) to real PNG bytes — this is an end-to-end check of the whole
// pipeline (PNG decode -> pixel repacking -> luminance/binarize -> QR
// detect/decode), not just a check that the code compiles.
Future<Uint8List> _renderQrPng(String content) async {
  final qrCode = Encoder.encode(content, ErrorCorrectionLevel.l);
  final matrix = qrCode.matrix!;
  const moduleSize = 8;
  const quietZoneModules = 4;
  final size = (matrix.width + quietZoneModules * 2) * moduleSize;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
    Paint()..color = const Color(0xFFFFFFFF),
  );
  final blackPaint = Paint()..color = const Color(0xFF000000);
  for (var y = 0; y < matrix.height; y++) {
    for (var x = 0; x < matrix.width; x++) {
      if (matrix.get(x, y) == 1) {
        canvas.drawRect(
          Rect.fromLTWH(
            ((quietZoneModules + x) * moduleSize).toDouble(),
            ((quietZoneModules + y) * moduleSize).toDouble(),
            moduleSize.toDouble(),
            moduleSize.toDouble(),
          ),
          blackPaint,
        );
      }
    }
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  return byteData!.buffer.asUint8List();
}

Future<Uint8List> _renderBlankPng() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(const Rect.fromLTWH(0, 0, 200, 200), Paint()..color = const Color(0xFFFFFFFF));
  final picture = recorder.endRecording();
  final image = await picture.toImage(200, 200);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  return byteData!.buffer.asUint8List();
}

void main() {
  test('decodes a real QR code image back to its original text', () async {
    const payload = '{"itemId":455}';
    final pngBytes = await _renderQrPng(payload);

    final result = await ImageBarcodeDecoder().decode(pngBytes);

    expect(result, payload);
  });

  test('decodes a short numeric QR code', () async {
    const payload = '12345';
    final pngBytes = await _renderQrPng(payload);

    final result = await ImageBarcodeDecoder().decode(pngBytes);

    expect(result, payload);
  });

  test('returns null for an image with no QR code, without throwing', () async {
    final pngBytes = await _renderBlankPng();

    final result = await ImageBarcodeDecoder().decode(pngBytes);

    expect(result, isNull);
  });
}
