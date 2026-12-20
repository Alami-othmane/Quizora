import 'package:flutter/material.dart';

class QuizoraLogoMark extends StatelessWidget {
  const QuizoraLogoMark({super.key, this.size = 48, this.showShadow = false});

  final double size;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.24);
    return Container(
      width: size,
      height: size,
      decoration: showShadow
          ? BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F1D36).withValues(alpha: 0.16),
                  blurRadius: size * 0.28,
                  offset: Offset(0, size * 0.12),
                ),
              ],
            )
          : null,
      child: ClipRRect(
        borderRadius: radius,
        child: CustomPaint(
          size: Size.square(size),
          painter: const _QuizoraMarkPainter(),
        ),
      ),
    );
  }
}

class _QuizoraMarkPainter extends CustomPainter {
  const _QuizoraMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final rect = Offset.zero & size;

    // Deep navy gradient backdrop (#172C52 -> #0B1629)
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF172C52), Color(0xFF0B1629)],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // Subtle ambient teal glow behind the spark
    final glowCenter = Offset(w * 0.78, w * 0.22);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF14B8A6).withValues(alpha: 0.24),
          const Color(0xFF14B8A6).withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: glowCenter, radius: w * 0.42));
    canvas.drawCircle(glowCenter, w * 0.42, glowPaint);

    // Crisp white geometric Q ring
    final ringPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.108
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(Offset(w * 0.485, w * 0.485), w * 0.255, ringPaint);

    // Signature teal diagonal Q tail
    final tailStart = Offset(w * 0.565, w * 0.565);
    final tailEnd = Offset(w * 0.76, w * 0.76);
    final tailPaint = Paint()
      ..shader =
          const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2DD4BF), Color(0xFF0D9488)],
          ).createShader(
            Rect.fromPoints(
              Offset(w * 0.48, w * 0.48),
              Offset(w * 0.86, w * 0.86),
            ),
          )
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.106
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(tailStart, tailEnd, tailPaint);

    // 4-point knowledge spark at upper-right
    final sx = w * 0.785;
    final sy = w * 0.215;
    final sr = w * 0.102;
    final c = sr * 0.24;
    final spark = Path()
      ..moveTo(sx, sy - sr)
      ..cubicTo(sx + c, sy - c, sx + c, sy - c, sx + sr, sy)
      ..cubicTo(sx + c, sy + c, sx + c, sy + c, sx, sy + sr)
      ..cubicTo(sx - c, sy + c, sx - c, sy + c, sx - sr, sy)
      ..cubicTo(sx - c, sy - c, sx - c, sy - c, sx, sy - sr)
      ..close();
    canvas.drawPath(spark, Paint()..color = const Color(0xFF2DD4BF));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
