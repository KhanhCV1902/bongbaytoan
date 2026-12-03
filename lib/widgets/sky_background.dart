import 'package:flutter/material.dart';

/// Nền trời xanh với mặt trời, mây trôi và đồi cỏ.
class SkyPainter extends CustomPainter {
  SkyPainter(this.time);

  /// Thời gian (giây) để mây trôi.
  final double time;

  static const _clouds = [
    // (vị trí y theo tỉ lệ, kích thước, tốc độ px/s, độ lệch ban đầu)
    (0.10, 1.0, 12.0, 0.1),
    (0.24, 0.7, 18.0, 0.6),
    (0.40, 0.85, 9.0, 0.35),
    (0.58, 0.6, 15.0, 0.85),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF6EC6F5), Color(0xFFBFE6FF), Color(0xFFE8F7FF)],
        ).createShader(rect),
    );

    // Mặt trời
    final sun = Offset(w * 0.86, h * 0.07);
    canvas.drawCircle(
        sun, 58, Paint()..color = const Color(0xFFFFF59D).withOpacity(0.35));
    canvas.drawCircle(sun, 36, Paint()..color = const Color(0xFFFFEE58));

    // Mây
    final cloudPaint = Paint()..color = Colors.white.withOpacity(0.92);
    for (final (yFrac, scale, speed, offset) in _clouds) {
      final span = w + 240;
      final x = (offset * span + time * speed) % span - 120;
      _drawCloud(canvas, Offset(x, h * yFrac), scale, cloudPaint);
    }

    // Đồi cỏ
    final back = Path()
      ..moveTo(0, h * 0.86)
      ..quadraticBezierTo(w * 0.25, h * 0.80, w * 0.55, h * 0.86)
      ..quadraticBezierTo(w * 0.80, h * 0.91, w, h * 0.84)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(back, Paint()..color = const Color(0xFFAED581));
    final front = Path()
      ..moveTo(0, h * 0.92)
      ..quadraticBezierTo(w * 0.35, h * 0.87, w * 0.70, h * 0.93)
      ..quadraticBezierTo(w * 0.88, h * 0.96, w, h * 0.92)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(front, Paint()..color = const Color(0xFF8BC34A));
  }

  void _drawCloud(Canvas canvas, Offset c, double s, Paint paint) {
    canvas.drawCircle(c + Offset(-30 * s, 6 * s), 22 * s, paint);
    canvas.drawCircle(c + Offset(0, -8 * s), 30 * s, paint);
    canvas.drawCircle(c + Offset(32 * s, 4 * s), 24 * s, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: c + Offset(0, 14 * s), width: 110 * s, height: 26 * s),
        Radius.circular(13 * s),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(SkyPainter oldDelegate) => oldDelegate.time != time;
}
