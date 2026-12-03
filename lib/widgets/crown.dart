import 'dart:math';

import 'package:flutter/material.dart';

/// Vương miện nhỏ (mỗi đảo) — vàng khi đã đạt, viền xám mờ khi chưa đạt.
class CrownIcon extends StatelessWidget {
  const CrownIcon({
    super.key,
    this.size = 24,
    this.earned = true,
    this.onLight = false,
  });

  final double size;
  final bool earned;

  /// Đặt trên nền sáng: vương miện chưa đạt vẽ viền xám thay vì viền trắng.
  final bool onLight;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size * 0.82),
      painter: _CrownPainter(
        style: earned
            ? _CrownStyle.gold
            : (onLight ? _CrownStyle.emptyOnLight : _CrownStyle.empty),
      ),
    );
  }
}

/// Vương miện lớn khi chinh phục cả 5 đảo: vầng sáng nhấp nháy,
/// vệt sáng lướt qua và lấp lánh xung quanh.
class GrandCrown extends StatefulWidget {
  const GrandCrown({super.key, this.size = 64, this.animate = true});

  final double size;
  final bool animate;

  @override
  State<GrandCrown> createState() => _GrandCrownState();
}

class _GrandCrownState extends State<GrandCrown>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    if (widget.animate) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 1.35,
      height: s * 1.2,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final glow = 0.55 + 0.45 * sin(t * 2 * pi);
          return Stack(
            alignment: Alignment.center,
            children: [
              // Vầng sáng
              Container(
                width: s * 1.25,
                height: s * 1.1,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFFFF59D).withOpacity(0.9 * glow),
                      const Color(0xFFFFB300).withOpacity(0.35 * glow),
                      const Color(0x00FFB300),
                    ],
                  ),
                ),
              ),
              CustomPaint(
                size: Size(s, s * 0.82),
                painter: _CrownPainter(style: _CrownStyle.grand, shimmer: t),
              ),
              // Lấp lánh
              for (var i = 0; i < 4; i++)
                _sparkle(
                  s,
                  angle: i * pi / 2 + pi / 4,
                  phase: (t + i * 0.25) % 1.0,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _sparkle(double s, {required double angle, required double phase}) {
    final scale = sin(phase * pi);
    final r = s * 0.6;
    return Transform.translate(
      offset: Offset(cos(angle) * r, sin(angle) * r * 0.85),
      child: Transform.scale(
        scale: scale,
        child: Icon(
          Icons.auto_awesome,
          size: s * 0.26,
          color: Colors.white,
          shadows: const [Shadow(color: Color(0xFFFFB300), blurRadius: 6)],
        ),
      ),
    );
  }
}

enum _CrownStyle { gold, grand, empty, emptyOnLight }

class _CrownPainter extends CustomPainter {
  _CrownPainter({required this.style, this.shimmer = -1});

  final _CrownStyle style;

  /// 0..1: vị trí vệt sáng lướt qua (chỉ dùng cho vương miện lớn).
  final double shimmer;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final body = Path()
      ..moveTo(w * 0.1, h * 0.8)
      ..lineTo(w * 0.04, h * 0.3)
      ..lineTo(w * 0.29, h * 0.52)
      ..lineTo(w * 0.5, h * 0.12)
      ..lineTo(w * 0.71, h * 0.52)
      ..lineTo(w * 0.96, h * 0.3)
      ..lineTo(w * 0.9, h * 0.8)
      ..close();
    final band = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.08, h * 0.74, w * 0.92, h * 0.97),
      Radius.circular(h * 0.06),
    );
    final tips = [
      Offset(w * 0.04, h * 0.27),
      Offset(w * 0.5, h * 0.09),
      Offset(w * 0.96, h * 0.27),
    ];
    final tipR = w * 0.075;

    if (style == _CrownStyle.empty || style == _CrownStyle.emptyOnLight) {
      final light = style == _CrownStyle.emptyOnLight;
      final outline = Paint()
        ..color =
            light ? const Color(0xFFB0BEC5) : Colors.white.withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.5, w * 0.07)
        ..strokeJoin = StrokeJoin.round;
      final fill = Paint()
        ..color =
            light ? const Color(0xFFECEFF1) : Colors.black.withOpacity(0.12);
      canvas.drawPath(body, fill);
      canvas.drawRRect(band, fill);
      canvas.drawPath(body, outline);
      canvas.drawRRect(band, outline);
      return;
    }

    final grand = style == _CrownStyle.grand;
    final rect = Offset.zero & size;
    final gold = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: grand
            ? const [Color(0xFFFFF59D), Color(0xFFFFC400), Color(0xFFFF6D00)]
            : const [Color(0xFFFFE082), Color(0xFFFFB300), Color(0xFFF57C00)],
      ).createShader(rect);
    final edge = Paint()
      ..color = grand ? const Color(0xFFBF360C) : const Color(0xFFE65100)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.0, w * 0.045)
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(body, gold);
    canvas.drawPath(body, edge);
    canvas.drawRRect(band, gold);
    canvas.drawRRect(band, edge);
    for (final t in tips) {
      canvas.drawCircle(
        t,
        tipR,
        Paint()
          ..color = grand ? const Color(0xFFE040FB) : const Color(0xFFFFF8E1),
      );
      canvas.drawCircle(t, tipR, edge);
    }

    // Ngọc trên đai
    final gems = grand
        ? const [Color(0xFFE91E63), Color(0xFF2979FF), Color(0xFF00E676)]
        : const [Color(0xFFE53935), Color(0xFF1E88E5), Color(0xFF43A047)];
    for (var i = 0; i < 3; i++) {
      final c = Offset(w * (0.3 + i * 0.2), h * 0.855);
      final r = h * (i == 1 ? 0.085 : 0.065);
      canvas.drawCircle(c, r, Paint()..color = gems[i]);
      canvas.drawCircle(c - Offset(r * 0.3, r * 0.3), r * 0.35,
          Paint()..color = Colors.white.withOpacity(0.7));
    }
    if (grand) {
      // Viên ngọc lớn ở giữa thân
      final c = Offset(w * 0.5, h * 0.5);
      final gem = Path()
        ..moveTo(c.dx, c.dy - h * 0.12)
        ..lineTo(c.dx + w * 0.08, c.dy)
        ..lineTo(c.dx, c.dy + h * 0.12)
        ..lineTo(c.dx - w * 0.08, c.dy)
        ..close();
      canvas.drawPath(gem, Paint()..color = const Color(0xFFD500F9));
      canvas.drawPath(gem, edge);
    }

    // Vệt sáng lướt qua
    if (shimmer >= 0) {
      canvas.save();
      canvas.clipPath(Path()
        ..addPath(body, Offset.zero)
        ..addRRect(band));
      final x = -w * 0.4 + shimmer * w * 1.8;
      canvas.drawPath(
        Path()
          ..moveTo(x, 0)
          ..lineTo(x + w * 0.18, 0)
          ..lineTo(x - w * 0.12, h)
          ..lineTo(x - w * 0.3, h)
          ..close(),
        Paint()..color = Colors.white.withOpacity(0.55),
      );
      canvas.restore();
    } else {
      // Ánh sáng tĩnh nhẹ
      canvas.drawLine(
        Offset(w * 0.2, h * 0.62),
        Offset(w * 0.26, h * 0.45),
        Paint()
          ..color = Colors.white.withOpacity(0.6)
          ..strokeWidth = max(1.0, w * 0.05)
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_CrownPainter oldDelegate) =>
      oldDelegate.style != style || oldDelegate.shimmer != shimmer;
}

/// Hàng 5 vương miện nhỏ: đã đạt thì vàng, chưa thì viền mờ.
class CrownRow extends StatelessWidget {
  const CrownRow({
    super.key,
    required this.earned,
    required this.total,
    this.size = 18,
    this.spacing = 3,
    this.onLight = false,
  });

  final List<bool> earned;
  final int total;
  final double size;
  final double spacing;
  final bool onLight;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) SizedBox(width: spacing),
          CrownIcon(
            key: ValueKey('crown-$i-${earned[i]}'),
            size: size,
            earned: earned[i],
            onLight: onLight,
          ),
        ],
      ],
    );
  }
}
