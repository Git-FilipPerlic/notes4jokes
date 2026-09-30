import 'package:flutter/material.dart';

/// Wraps [child] in a paper-like surface: solid color, horizontal ruling
/// lines, and a vertical margin line (like a legal pad or a school notebook).
class LinedPaper extends StatelessWidget {
  final Widget child;
  final Color paperColor;
  final Color lineColor;
  final Color marginColor;
  final double lineHeight;
  final double marginOffset;
  final BorderRadiusGeometry borderRadius;

  const LinedPaper({
    super.key,
    required this.child,
    this.paperColor = const Color(0xFFFBF2A8),
    this.lineColor = const Color(0x40355C7D),
    this.marginColor = const Color(0xFF7A1631),
    this.lineHeight = 25.2,
    this.marginOffset = 40,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: paperColor,
          boxShadow: const [
            BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        child: CustomPaint(
          painter: _LinedPaperPainter(
            lineColor: lineColor,
            marginColor: marginColor,
            lineHeight: lineHeight,
            marginOffset: marginOffset,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _LinedPaperPainter extends CustomPainter {
  final Color lineColor;
  final Color marginColor;
  final double lineHeight;
  final double marginOffset;

  _LinedPaperPainter({
    required this.lineColor,
    required this.marginColor,
    required this.lineHeight,
    required this.marginOffset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1;
    for (double y = lineHeight; y < size.height; y += lineHeight) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    final marginPaint = Paint()
      ..color = marginColor.withValues(alpha: 0.55)
      ..strokeWidth = 1.5;
    canvas.drawLine(
        Offset(marginOffset, 0), Offset(marginOffset, size.height), marginPaint);
  }

  @override
  bool shouldRepaint(covariant _LinedPaperPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor ||
      oldDelegate.marginColor != marginColor ||
      oldDelegate.lineHeight != lineHeight ||
      oldDelegate.marginOffset != marginOffset;
}
