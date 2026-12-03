import 'dart:math';

import 'package:flutter/material.dart';

class Particle {
  Particle({
    required this.position,
    required this.velocity,
    required this.color,
    required this.size,
    required this.life,
    required this.isCircle,
  }) : maxLife = life;

  Offset position;
  Offset velocity;
  final Color color;
  final double size;
  double life;
  final double maxLife;
  final bool isCircle;
  double rotation = 0;
}

class FloatingLabel {
  FloatingLabel({required this.text, required this.position, this.life = 1.0});

  final String text;
  Offset position;
  double life;
}

/// Tạo chùm pháo giấy khi bóng nổ.
List<Particle> createBurst(Offset center, Color color, Random rng) {
  const extra = [Colors.white, Color(0xFFFFEB3B), Color(0xFF80DEEA)];
  return List.generate(22, (i) {
    final angle = rng.nextDouble() * pi * 2;
    final speed = 120 + rng.nextDouble() * 260;
    return Particle(
      position: center,
      velocity: Offset(cos(angle), sin(angle)) * speed,
      color: i.isEven ? color : extra[rng.nextInt(extra.length)],
      size: 4 + rng.nextDouble() * 6,
      life: 0.6 + rng.nextDouble() * 0.5,
      isCircle: rng.nextBool(),
    );
  });
}

void updateParticles(List<Particle> particles, double dt) {
  for (final p in particles) {
    p.velocity = Offset(p.velocity.dx * 0.98, p.velocity.dy + 520 * dt);
    p.position += p.velocity * dt;
    p.rotation += dt * 8;
    p.life -= dt;
  }
  particles.removeWhere((p) => p.life <= 0);
}

class ParticlePainter extends CustomPainter {
  ParticlePainter(this.particles);

  final List<Particle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final p in particles) {
      paint.color = p.color.withOpacity((p.life / p.maxLife).clamp(0.0, 1.0));
      if (p.isCircle) {
        canvas.drawCircle(p.position, p.size / 2, paint);
      } else {
        canvas.save();
        canvas.translate(p.position.dx, p.position.dy);
        canvas.rotate(p.rotation);
        canvas.drawRect(
          Rect.fromCenter(
              center: Offset.zero, width: p.size, height: p.size * 0.5),
          paint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(ParticlePainter oldDelegate) => true;
}
