import 'package:material_ui/material_ui.dart';

/// Custom painter that draws a soft, static curved wave across the bottom of a card.
/// Automatically mirrors when [isRtl] is true.
class WaveCurvePainter extends CustomPainter {
  final Color color;
  final double phase; // 0.0 to 0.15, gives each card a distinct wave identity
  final bool isRtl;

  const WaveCurvePainter({
    required this.color,
    this.phase = 0.0,
    this.isRtl = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (isRtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }

    final w = size.width;
    final h = size.height;

    // Cubic bezier curve path
    final curve = Path()
      ..moveTo(0, h * 0.76)
      ..cubicTo(
        w * 0.25,
        h * (0.60 + phase),
        w * 0.55,
        h * (0.95 - phase),
        w,
        h * 0.70,
      );

    // Closed path for subtle wave fill
    final fill = Path.from(curve)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..color = color.withValues(alpha: 0.16)
        ..style = PaintingStyle.fill,
    );

    // Stroke line along the curve crest
    canvas.drawPath(
      curve,
      Paint()
        ..color = color.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(WaveCurvePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.phase != phase ||
        oldDelegate.isRtl != isRtl;
  }
}
