import 'dart:math';
import 'dart:ui';

enum BalloonState { flying, wrong, leaving, popped }

const balloonPalette = <Color>[
  Color(0xFFEF5350), // đỏ
  Color(0xFFFF9800), // cam
  Color(0xFFFFB300), // vàng
  Color(0xFF66BB6A), // xanh lá
  Color(0xFF29B6F6), // xanh dương
  Color(0xFFAB47BC), // tím
  Color(0xFFEC407A), // hồng
];

class BalloonModel {
  BalloonModel({
    required this.id,
    required this.value,
    required this.isCorrect,
    required this.color,
    required this.baseX,
    required this.y,
    required this.speed,
    required this.phase,
    required this.swayAmp,
  });

  final int id;
  final int value;
  final bool isCorrect;
  final Color color;

  /// Tâm theo chiều ngang của làn bóng (px).
  final double baseX;

  /// Mép trên của quả bóng (px), giảm dần khi bóng bay lên.
  double y;

  /// Tốc độ bay lên (px/giây).
  final double speed;

  /// Pha dao động để bóng đung đưa qua lại.
  double phase;
  final double swayAmp;

  BalloonState state = BalloonState.flying;

  /// Thời gian còn lại của hiệu ứng rung khi chạm sai.
  double wrongTimer = 0;
  double opacity = 1;

  double get x => baseX + sin(phase) * swayAmp;
}
