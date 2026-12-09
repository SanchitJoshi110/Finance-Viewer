import 'package:flutter/material.dart';

/// Dims everything outside [frameRect] and draws corner brackets around it,
/// showing the user where to place the code.
class ScanFrameOverlay extends StatelessWidget {
  const ScanFrameOverlay({super.key, required this.frameRect});

  final Rect frameRect;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: _ScanFramePainter(frameRect: frameRect),
    );
  }
}

class _ScanFramePainter extends CustomPainter {
  _ScanFramePainter({required this.frameRect});

  static const double _cornerRadius = 16;
  static const double _cornerLength = 32;

  final Rect frameRect;

  @override
  void paint(Canvas canvas, Size size) {
    final frameShape = RRect.fromRectAndRadius(
      frameRect,
      const Radius.circular(_cornerRadius),
    );

    final dimmedArea = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRRect(frameShape),
    );
    canvas.drawPath(dimmedArea, Paint()..color = Colors.black54);

    final cornerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final left = frameRect.left;
    final top = frameRect.top;
    final right = frameRect.right;
    final bottom = frameRect.bottom;
    const radius = _cornerRadius;
    const length = _cornerLength;

    final corners = Path()
      // Top-left
      ..moveTo(left, top + length)
      ..lineTo(left, top + radius)
      ..arcToPoint(Offset(left + radius, top), radius: const Radius.circular(radius))
      ..lineTo(left + length, top)
      // Top-right
      ..moveTo(right - length, top)
      ..lineTo(right - radius, top)
      ..arcToPoint(Offset(right, top + radius), radius: const Radius.circular(radius))
      ..lineTo(right, top + length)
      // Bottom-right
      ..moveTo(right, bottom - length)
      ..lineTo(right, bottom - radius)
      ..arcToPoint(Offset(right - radius, bottom), radius: const Radius.circular(radius))
      ..lineTo(right - length, bottom)
      // Bottom-left
      ..moveTo(left + length, bottom)
      ..lineTo(left + radius, bottom)
      ..arcToPoint(Offset(left, bottom - radius), radius: const Radius.circular(radius))
      ..lineTo(left, bottom - length);

    canvas.drawPath(corners, cornerPaint);
  }

  @override
  bool shouldRepaint(_ScanFramePainter oldDelegate) => oldDelegate.frameRect != frameRect;
}
