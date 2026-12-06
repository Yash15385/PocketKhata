import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Custom-painted Pocket Khata emblem:
/// red-cloth-bound Indian Khata notebook with cream ruled pages,
/// gold stitched spine, stamped gold ₹ symbol, and fountain pen nib.
class KhataLogo extends StatelessWidget {
  const KhataLogo({
    super.key,
    this.size = 96,
    this.showShadow = true,
  });

  final double size;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: KhataLogoPainter(showShadow: showShadow),
      ),
    );
  }
}

class KhataLogoPainter extends CustomPainter {
  const KhataLogoPainter({this.showShadow = true});

  final bool showShadow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final bookW = s * 0.68;
    final bookH = s * 0.86;
    final left = (s - bookW) / 2 - s * 0.02;
    final top = (s - bookH) / 2 - s * 0.015;
    final right = left + bookW;
    final bottom = top + bookH;
    final radius = Radius.circular(s * 0.06);

    // 1. Soft shadow
    if (showShadow) {
      final shadowRRect = RRect.fromRectAndRadius(
        Rect.fromLTRB(
          left + s * 0.035,
          top + s * 0.045,
          right + s * 0.055,
          bottom + s * 0.055,
        ),
        radius,
      );
      canvas.drawRRect(
        shadowRRect,
        Paint()
          ..color = const Color(0x452A0A0A)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.04),
      );
    }

    // 2. Peeking cream ruled pages
    final pagesRect = Rect.fromLTRB(
      left + s * 0.04,
      top + s * 0.035,
      right + s * 0.045,
      bottom + s * 0.04,
    );
    final pagesRRect = RRect.fromRectAndRadius(pagesRect, radius);
    canvas.drawRRect(pagesRRect, Paint()..color = const Color(0xFFFAF6EE));
    canvas.drawRRect(
      pagesRRect,
      Paint()
        ..color = const Color(0xFFD2C5B0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, s * 0.012),
    );

    // Ruled blue lines peeking on right edge
    final linePaint = Paint()
      ..color = const Color(0xFFDCE4EC)
      ..strokeWidth = math.max(0.8, s * 0.008);
    for (double y = pagesRect.top + s * 0.08;
        y < pagesRect.bottom - s * 0.04;
        y += s * 0.045) {
      canvas.drawLine(
        Offset(right - s * 0.01, y),
        Offset(pagesRect.right - s * 0.01, y),
        linePaint,
      );
    }

    // Red margin line peeking on bottom edge
    canvas.drawLine(
      Offset(left + bookW * 0.25, bottom),
      Offset(left + bookW * 0.25, pagesRect.bottom - s * 0.006),
      Paint()
        ..color = const Color(0xFFE57373)
        ..strokeWidth = math.max(1.0, s * 0.012),
    );

    // 3. Red cloth-bound cover
    final coverRect = Rect.fromLTRB(left, top, right, bottom);
    final coverRRect = RRect.fromRectAndRadius(coverRect, radius);
    canvas.drawRRect(coverRRect, Paint()..color = const Color(0xFFA81D24));
    canvas.drawRRect(
      coverRRect,
      Paint()
        ..color = const Color(0xFF741014)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, s * 0.014),
    );

    // Darker cloth spine on the left
    final spineW = bookW * 0.16;
    canvas.save();
    canvas.clipRRect(coverRRect);
    canvas.drawRect(
      Rect.fromLTWH(left, top, spineW, bookH),
      Paint()..color = const Color(0xFF781218),
    );

    // Gold stitched thread along spine seam
    final seamX = left + spineW + s * 0.018;
    final stitchPaint = Paint()
      ..color = const Color(0xFFE6C163)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(1.0, s * 0.014);
    for (double y = top + s * 0.06; y < bottom - s * 0.07; y += s * 0.068) {
      canvas.drawLine(
        Offset(seamX, y),
        Offset(seamX, y + s * 0.036),
        stitchPaint,
      );
    }
    canvas.restore();

    // Inner gold foil border
    final inset = s * 0.038;
    final innerRect = Rect.fromLTRB(
      left + spineW + inset,
      top + inset,
      right - inset,
      bottom - inset,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(innerRect, Radius.circular(s * 0.03)),
      Paint()
        ..color = const Color(0xFFD4AF37).withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, s * 0.011),
    );

    // 4. Stamped Gold ₹ symbol centered on cover
    final coverCx = innerRect.center.dx;
    final coverCy = innerRect.center.dy - s * 0.01;
    final rH = bookW * 0.42;
    final rW = rH * 0.68;
    final rx0 = coverCx - rW * 0.5;
    final rx1 = coverCx + rW * 0.5;
    final ry0 = coverCy - rH * 0.5;
    final strokeW = math.max(2.0, s * 0.036);

    void drawRupee(double dx, double dy, Color color) {
      final p = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = strokeW;

      final x0 = rx0 + dx;
      final x1 = rx1 + dx;
      final y0 = ry0 + dy;
      final yMid = y0 + rH * 0.26;
      final yNeck = y0 + rH * 0.54;
      final yBot = y0 + rH;

      canvas.drawLine(Offset(x0, y0), Offset(x1, y0), p);
      canvas.drawLine(Offset(x0, yMid), Offset(x1, yMid), p);

      final arcPath = Path()
        ..moveTo(x0, y0)
        ..lineTo(x0 + rW * 0.25, y0)
        ..quadraticBezierTo(
          x0 + rW * 0.88,
          (y0 + yNeck) / 2,
          x0 + rW * 0.25,
          yNeck,
        )
        ..lineTo(x0, yNeck)
        ..lineTo(x0 + rW * 0.78, yBot);
      canvas.drawPath(arcPath, p);
    }

    drawRupee(s * 0.008, s * 0.01, const Color(0xAA4A0C0E));
    drawRupee(0, 0, const Color(0xFFF5D878));

    // 5. Fountain pen nib resting diagonally at bottom-right
    canvas.save();
    canvas.translate(right - s * 0.055, bottom - s * 0.05);
    canvas.rotate(-38 * math.pi / 180);

    final nibLen = s * 0.26;
    final nibW = s * 0.11;

    final nibPath = Path()
      ..moveTo(0, -nibLen * 0.60)
      ..lineTo(nibW * 0.52, -nibLen * 0.08)
      ..lineTo(nibW * 0.34, nibLen * 0.36)
      ..lineTo(-nibW * 0.34, nibLen * 0.36)
      ..lineTo(-nibW * 0.52, -nibLen * 0.08)
      ..close();

    // Nib shadow
    canvas.save();
    canvas.translate(s * 0.012, s * 0.014);
    canvas.drawPath(nibPath, Paint()..color = const Color(0x55220606));
    canvas.restore();

    // Brass collar
    final collarPath = Path()
      ..moveTo(-nibW * 0.38, nibLen * 0.34)
      ..lineTo(nibW * 0.38, nibLen * 0.34)
      ..lineTo(nibW * 0.42, nibLen * 0.54)
      ..lineTo(-nibW * 0.42, nibLen * 0.54)
      ..close();
    canvas.drawPath(collarPath, Paint()..color = const Color(0xFFB3821F));

    // Gold nib body
    canvas.drawPath(nibPath, Paint()..color = const Color(0xFFF6D97A));
    canvas.drawPath(
      nibPath,
      Paint()
        ..color = const Color(0xFF7A5310)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, s * 0.012),
    );

    // Ink slit & breather hole
    final holeCenter = Offset(0, -nibLen * 0.11);
    canvas.drawLine(
      Offset(0, -nibLen * 0.55),
      holeCenter,
      Paint()
        ..color = const Color(0xFF281E16)
        ..strokeWidth = math.max(1.0, s * 0.013),
    );
    canvas.drawCircle(
      holeCenter,
      math.max(1.5, s * 0.018),
      Paint()..color = const Color(0xFF281E16),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant KhataLogoPainter oldDelegate) =>
      oldDelegate.showShadow != showShadow;
}
