import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/http_item_lookup_repository.dart';
import '../services/image_barcode_decoder.dart';
import '../services/item_lookup_repository.dart';
import '../services/scan_lookup_handler.dart';
import '../state/scan_cart_controller.dart';

/// The real "take or choose a photo" step — a thin wrapper around
/// FilePicker so tests can inject a fake instead of driving the real
/// native/browser picker UI (which isn't something a widget test can
/// do). Returns null when the user cancels.
Future<Uint8List?> pickImageBytes() async {
  final result = await FilePicker.pickFiles(type: FileType.image, withData: true);
  final files = result?.files;
  return (files != null && files.isNotEmpty) ? files.first.bytes : null;
}

/// TEMPORARY web-only stand-in for ScannerScreen: the production web
/// host is HTTP-only today, so live camera scanning (getUserMedia, via
/// mobile_scanner) can't run in the browser. This screen lets the user
/// pick or take a photo instead (a plain file picker, which does not
/// need HTTPS — on iOS Safari it offers both "Take Photo" and "Photo
/// Library"), then decodes a QR code from that static image. QR-only —
/// see ImageBarcodeDecoder for why. Remove this once the web host has
/// HTTPS and web reuses ScannerScreen directly.
class WebImageScannerScreen extends StatefulWidget {
  const WebImageScannerScreen({
    super.key,
    required this.cart,
    required this.databaseName,
    this.repository,
    this.pickImageBytes,
    this.decode,
  });

  final ScanCartController cart;
  final String databaseName;
  final ItemLookupRepository? repository;

  /// Injectable for tests — defaults to the real file-picker call.
  final Future<Uint8List?> Function()? pickImageBytes;

  /// Injectable for tests — defaults to the real zxing2-backed decoder.
  final Future<String?> Function(Uint8List)? decode;

  @override
  State<WebImageScannerScreen> createState() => _WebImageScannerScreenState();
}

class _WebImageScannerScreenState extends State<WebImageScannerScreen> {
  late final ItemLookupRepository _repository = widget.repository ?? HttpItemLookupRepository();
  late final Future<Uint8List?> Function() _pickImageBytes = widget.pickImageBytes ?? pickImageBytes;
  late final Future<String?> Function(Uint8List) _decode = widget.decode ?? ImageBarcodeDecoder().decode;
  bool _isBusy = false;

  Future<void> _pickAndScan() async {
    if (_isBusy) return;

    Uint8List? bytes;
    try {
      bytes = await _pickImageBytes();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the photo picker. Try again.')),
      );
      return;
    }

    if (bytes == null) return; // User cancelled — not an error.

    setState(() => _isBusy = true);

    String? rawValue;
    try {
      rawValue = await _decode(bytes);
    } catch (_) {
      rawValue = null;
    }

    if (!mounted) return;

    if (rawValue == null || rawValue.trim().isEmpty) {
      setState(() => _isBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not read a code in that photo. Try again with the code centered, in focus, and well-lit.'),
        ),
      );
      return;
    }

    final errorMessage = await resolveScannedBarcode(
      repository: _repository,
      cart: widget.cart,
      databaseName: widget.databaseName,
      rawValue: rawValue.trim(),
    );

    if (!mounted) return;

    if (errorMessage != null) {
      setState(() => _isBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage)));
      return;
    }

    HapticFeedback.mediumImpact();
    // The Cart screen that opened this one is still underneath, so
    // popping back to it is the "show the cart after a scan" step —
    // same as ScannerScreen does after a live scan.
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan a product')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isBusy) ...[
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                const Text('Reading code…'),
              ] else ...[
                const Icon(Icons.qr_code_scanner, size: 56),
                const SizedBox(height: 16),
                const Text(
                  'Live camera scanning isn\'t available on web yet. '
                  'Take or choose a photo of the QR code instead.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _pickAndScan,
                  child: const Text('Take or choose photo'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
