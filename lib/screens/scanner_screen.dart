import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/http_item_lookup_repository.dart';
import '../services/item_lookup_repository.dart';
import '../services/scan_lookup_handler.dart';
import '../state/scan_cart_controller.dart';
import '../widgets/scan_frame_overlay.dart';

/// Scans a QR code or barcode and looks up its raw text against
/// ItemMaster.ItemAltCode (see api_sqlserver/item_by_barcode.php).
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({
    super.key,
    required this.cart,
    required this.databaseName,
    this.repository,
  });

  final ScanCartController cart;
  final String databaseName;
  final ItemLookupRepository? repository;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  late final ItemLookupRepository _repository = widget.repository ?? HttpItemLookupRepository();
  bool _isHandlingScan = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isHandlingScan) return;

    if (capture.barcodes.isEmpty) return;
    final rawValue = capture.barcodes.first.rawValue?.trim();
    if (rawValue == null || rawValue.isEmpty) return;

    _isHandlingScan = true;

    final errorMessage = await resolveScannedBarcode(
      repository: _repository,
      cart: widget.cart,
      databaseName: widget.databaseName,
      rawValue: rawValue,
    );

    if (!mounted) return;

    if (errorMessage != null) {
      _isHandlingScan = false;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage)));
      return;
    }

    HapticFeedback.mediumImpact();

    // The Cart screen that opened the scanner is still underneath, so
    // popping back to it is the "show the cart after a scan" step.
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan a product')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final frameRect = _scanFrameRect(constraints.biggest);
          return MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            scanWindow: frameRect,
            overlayBuilder: (context, _) => ScanFrameOverlay(frameRect: frameRect),
            errorBuilder: (context, error) => _ScannerError(error: error),
          );
        },
      ),
    );
  }
}

/// Centered square covering 70% of the shorter side; both the on-screen
/// frame and the area actually scanned use this rectangle.
Rect _scanFrameRect(Size previewSize) {
  final frameSide = previewSize.shortestSide * 0.7;
  return Rect.fromCenter(
    center: previewSize.center(Offset.zero),
    width: frameSide,
    height: frameSide,
  );
}

class _ScannerError extends StatelessWidget {
  const _ScannerError({required this.error});

  final MobileScannerException error;

  @override
  Widget build(BuildContext context) {
    final message = switch (error.errorCode) {
      MobileScannerErrorCode.permissionDenied =>
        'Camera permission is required to scan codes.\nEnable it in your device settings.',
      _ => 'Camera unavailable. Please try again.',
    };

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}
