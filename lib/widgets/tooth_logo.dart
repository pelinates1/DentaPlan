import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Custom vector tooth emblem styled in Gece & Buz Mavi palette.
class ToothLogo extends StatelessWidget {
  const ToothLogo({super.key, this.size = 76});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.cobaltBlue,
            AppTheme.iceBlue,
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: AppTheme.skyLight,
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.iceBlue.withValues(alpha: 0.30),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: EdgeInsets.all(size * 0.2),
      child: CustomPaint(
        painter: _ToothPainter(),
      ),
    );
  }
}

class _ToothPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path = Path()
      // Top center dip between the two crown cusps
      ..moveTo(w * 0.50, h * 0.16)
      // Right crown cusp
      ..cubicTo(w * 0.62, h * 0.04, w * 0.88, h * 0.06, w * 0.90, h * 0.28)
      // Right cheek down to waist
      ..cubicTo(w * 0.92, h * 0.48, w * 0.82, h * 0.60, w * 0.78, h * 0.78)
      // Right root tip
      ..cubicTo(w * 0.75, h * 0.94, w * 0.63, h * 0.96, w * 0.59, h * 0.82)
      // Inner arch between roots
      ..cubicTo(w * 0.55, h * 0.68, w * 0.53, h * 0.64, w * 0.50, h * 0.64)
      ..cubicTo(w * 0.47, h * 0.64, w * 0.45, h * 0.68, w * 0.41, h * 0.82)
      // Left root tip
      ..cubicTo(w * 0.37, h * 0.96, w * 0.25, h * 0.94, w * 0.22, h * 0.78)
      // Left cheek up from waist
      ..cubicTo(w * 0.18, h * 0.60, w * 0.08, h * 0.48, w * 0.10, h * 0.28)
      // Left crown cusp back to top center dip
      ..cubicTo(w * 0.12, h * 0.06, w * 0.38, h * 0.04, w * 0.50, h * 0.16)
      ..close();

    final fillPaint = Paint()
      ..color = const Color(0xFFF8FAFC)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = const Color(0xFF0C4A6E).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);

    // Subtle icy gleam on left crown cusp
    final shinePath = Path()
      ..moveTo(w * 0.24, h * 0.26)
      ..quadraticBezierTo(w * 0.27, h * 0.17, w * 0.36, h * 0.17);
    final shinePaint = Paint()
      ..color = AppTheme.skyLight.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(shinePath, shinePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
