import 'dart:math';

import 'package:flutter/material.dart';

import '../game/balloon_model.dart';
import 'color_utils.dart';

/// Hình quả bóng bay (thân + nút thắt + dây) với số ở giữa.
class BalloonShape extends StatelessWidget {
  const BalloonShape({
    super.key,
    required this.color,
    required this.width,
    this.label,
  });

  /// Chiều cao thân bóng so với chiều rộng.
  static const bodyRatio = 1.2;

  /// Tổng chiều cao (kể cả dây) so với chiều rộng.
  static const totalRatio = 1.85;

  final Color color;
  final double width;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final text = label;
    return SizedBox(
      width: width,
      height: width * totalRatio,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _BalloonPainter(color))),
          if (text != null)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: width * bodyRatio * 0.9,
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: width * 0.1),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      text,
                      style: TextStyle(
                        fontSize: width * 0.42,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            color: darken(color, 0.3),
                            offset: const Offset(0, 2),
                            blurRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BalloonPainter extends CustomPainter {
  _BalloonPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final bodyH = w * BalloonShape.bodyRatio;

    // Dây bóng
    final knotBottom = bodyH + w * 0.09;
    final string = Path()
      ..moveTo(w / 2, knotBottom)
      ..cubicTo(
        w / 2 - w * 0.12,
        knotBottom + (size.height - knotBottom) * 0.35,
        w / 2 + w * 0.12,
        knotBottom + (size.height - knotBottom) * 0.65,
        w / 2,
        size.height,
      );
    canvas.drawPath(
      string,
      Paint()
        ..color = const Color(0xFF78909C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Thân bóng
    final body = Path()
      ..moveTo(w / 2, bodyH)
      ..cubicTo(w * 0.15, bodyH * 0.85, 0, bodyH * 0.62, 0, bodyH * 0.42)
      ..cubicTo(0, bodyH * 0.15, w * 0.22, 0, w / 2, 0)
      ..cubicTo(w * 0.78, 0, w, bodyH * 0.15, w, bodyH * 0.42)
      ..cubicTo(w, bodyH * 0.62, w * 0.85, bodyH * 0.85, w / 2, bodyH)
      ..close();
    canvas.drawShadow(body, Colors.black, 3, false);
    canvas.drawPath(
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.45),
          radius: 0.95,
          colors: [lighten(color, 0.18), color, darken(color, 0.12)],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromLTWH(0, 0, w, bodyH)),
    );

    // Nút thắt
    final knot = Path()
      ..moveTo(w / 2, bodyH - 2)
      ..lineTo(w / 2 - w * 0.07, knotBottom)
      ..lineTo(w / 2 + w * 0.07, knotBottom)
      ..close();
    canvas.drawPath(knot, Paint()..color = darken(color, 0.12));

    // Vệt sáng
    canvas.save();
    canvas.translate(w * 0.28, bodyH * 0.24);
    canvas.rotate(-pi / 5);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.14, height: w * 0.26),
      Paint()..color = Colors.white.withOpacity(0.45),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BalloonPainter old) => old.color != color;
}

/// Quả bóng trong màn chơi: đung đưa, rung khi chạm sai, mờ dần khi bay đi.
class GameBalloon extends StatelessWidget {
  const GameBalloon({
    super.key,
    required this.model,
    required this.width,
    required this.onTap,
  });

  final BalloonModel model;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = model;
    final shake = b.wrongTimer > 0 ? sin(b.wrongTimer * 45) * 7 : 0.0;
    final color =
        b.state == BalloonState.wrong ? const Color(0xFFB0BEC5) : b.color;
    return Transform.translate(
      offset: Offset(shake, 0),
      child: Transform.rotate(
        angle: cos(b.phase) * 0.07,
        alignment: Alignment.bottomCenter,
        child: Opacity(
          opacity: b.opacity.clamp(0.0, 1.0),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => onTap(),
            child: BalloonShape(
              color: color,
              width: width,
              label: '${b.value}',
            ),
          ),
        ),
      ),
    );
  }
}
