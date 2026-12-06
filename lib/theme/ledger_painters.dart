import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'ledger_theme.dart';

/// Paints authentic ruled pocket notebook paper with horizontal blue lines and a left crimson margin.
class RuledPaperPainter extends CustomPainter {
  RuledPaperPainter({
    required this.palette,
    this.lineSpacing = 56.0,
    this.marginX = 48.0,
    this.scrollOffset = 0.0,
    this.topPadding = 0.0,
  });

  final KhataPalette palette;
  final double lineSpacing;
  final double marginX;
  final double scrollOffset;
  final double topPadding;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = palette.paper;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final rulePaint = Paint()
      ..color = palette.ruledLine
      ..strokeWidth = 1.0;

    final offsetMod = (scrollOffset - topPadding) % lineSpacing;
    double y = lineSpacing - offsetMod;
    if (y < 0) y += lineSpacing;

    while (y <= size.height) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rulePaint);
      y += lineSpacing;
    }

    // Classic double vertical red ledger margin
    final marginPaint = Paint()
      ..color = palette.marginLine.withValues(alpha: 0.72)
      ..strokeWidth = 1.25;
    final secondaryMarginPaint = Paint()
      ..color = palette.marginLine.withValues(alpha: 0.30)
      ..strokeWidth = 0.9;

    canvas.drawLine(Offset(marginX, 0), Offset(marginX, size.height), marginPaint);
    canvas.drawLine(
      Offset(marginX + 3.5, 0),
      Offset(marginX + 3.5, size.height),
      secondaryMarginPaint,
    );
  }

  @override
  bool shouldRepaint(covariant RuledPaperPainter oldDelegate) {
    return oldDelegate.palette != palette ||
        oldDelegate.lineSpacing != lineSpacing ||
        oldDelegate.marginX != marginX ||
        oldDelegate.scrollOffset != scrollOffset ||
        oldDelegate.topPadding != topPadding;
  }
}

/// Paints a classic graph-paper sheet for the Summary & Bar Charts page.
class GraphPaperPainter extends CustomPainter {
  GraphPaperPainter({
    required this.palette,
    this.minorSpacing = 18.0,
    this.majorEvery = 5,
  });

  final KhataPalette palette;
  final double minorSpacing;
  final int majorEvery;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = palette.paper);

    final minorPaint = Paint()
      ..color = palette.ruledLine.withValues(alpha: 0.50)
      ..strokeWidth = 0.7;
    final majorPaint = Paint()
      ..color = palette.ruledLine.withValues(alpha: 0.95)
      ..strokeWidth = 1.1;

    int col = 0;
    for (double x = 0; x <= size.width; x += minorSpacing) {
      final paint = (col % majorEvery == 0) ? majorPaint : minorPaint;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      col++;
    }

    int row = 0;
    for (double y = 0; y <= size.height; y += minorSpacing) {
      final paint = (row % majorEvery == 0) ? majorPaint : minorPaint;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      row++;
    }
  }

  @override
  bool shouldRepaint(covariant GraphPaperPainter oldDelegate) {
    return oldDelegate.palette != palette ||
        oldDelegate.minorSpacing != minorSpacing ||
        oldDelegate.majorEvery != majorEvery;
  }
}

/// Paints a tactile paper sticky note with a serrated torn bottom edge.
class TornStickyNotePainter extends CustomPainter {
  TornStickyNotePainter({
    required this.fillColor,
    required this.borderColor,
    required this.shadowColor,
    this.toothWidth = 10.0,
    this.toothHeight = 4.5,
  });

  final Color fillColor;
  final Color borderColor;
  final Color shadowColor;
  final double toothWidth;
  final double toothHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    const r = 8.0;
    final bottomBase = size.height - toothHeight;

    path.moveTo(0, r);
    path.quadraticBezierTo(0, 0, r, 0);
    path.lineTo(size.width - r, 0);
    path.quadraticBezierTo(size.width, 0, size.width, r);
    path.lineTo(size.width, bottomBase);

    // Serrated torn bottom edge right-to-left
    double x = size.width;
    bool down = true;
    while (x > 0) {
      final nextX = math.max(0.0, x - toothWidth / 2);
      final targetY = down ? size.height : bottomBase - 0.5;
      path.lineTo(nextX, targetY);
      x = nextX;
      down = !down;
    }
    path.close();

    // Soft paper drop shadow
    canvas.save();
    canvas.translate(0, 3);
    canvas.drawPath(
      path,
      Paint()
        ..color = shadowColor
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.restore();

    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant TornStickyNotePainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.shadowColor != shadowColor;
  }
}

/// Draws a dashed tear-off rectangular frame around ledger stamp boxes.
class DashedFramePainter extends CustomPainter {
  DashedFramePainter({
    required this.color,
    this.radius = 10.0,
    this.dashLength = 5.0,
    this.gapLength = 3.5,
    this.strokeWidth = 1.1,
  });

  final Color color;
  final double radius;
  final double dashLength;
  final double gapLength;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = math.min(metric.length, distance + dashLength);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant DashedFramePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Hand-drawn style ink progress bar with diagonal sketch hatching for daily budget tracking.
class HandDrawnBudgetBarPainter extends CustomPainter {
  HandDrawnBudgetBarPainter({
    required this.progress,
    required this.fillColor,
    required this.inkColor,
    required this.trackColor,
  });

  final double progress;
  final Color fillColor;
  final Color inkColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final clamped = progress.clamp(0.0, 1.0);
    final rect = Rect.fromLTWH(1, 1, size.width - 2, size.height - 2);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));

    // Track
    canvas.drawRRect(rrect, Paint()..color = trackColor);

    // Fill with subtle diagonal pen-hatch lines
    if (clamped > 0) {
      final fillWidth = rect.width * clamped;
      final fillRect = Rect.fromLTWH(rect.left, rect.top, fillWidth, rect.height);
      canvas.save();
      canvas.clipRRect(rrect);
      canvas.drawRect(
        fillRect,
        Paint()..color = fillColor.withValues(alpha: 0.24),
      );
      final hatchPaint = Paint()
        ..color = fillColor.withValues(alpha: 0.72)
        ..strokeWidth = 1.6;
      for (double x = -rect.height; x < fillWidth + rect.height; x += 6.0) {
        canvas.drawLine(
          Offset(rect.left + x, rect.bottom),
          Offset(rect.left + x + rect.height, rect.top),
          hatchPaint,
        );
      }
      canvas.restore();
    }

    // Double hand-sketched ink border
    final outlinePaint = Paint()
      ..color = inkColor.withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas.drawRRect(rrect, outlinePaint);

    final secondStroke = RRect.fromRectAndRadius(
      rect.deflate(0.5),
      const Radius.circular(5.5),
    );
    canvas.drawRRect(
      secondStroke,
      Paint()
        ..color = inkColor.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(covariant HandDrawnBudgetBarPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.inkColor != inkColor ||
        oldDelegate.trackColor != trackColor;
  }
}
