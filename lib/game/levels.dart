import 'package:flutter/material.dart';

import 'question.dart';

/// Cấu hình một lượt chơi — dùng chung cho Luyện tập và Phiêu lưu.
class GameConfig {
  const GameConfig({
    required this.operation,
    required this.difficulty,
    this.questionCount = 15,
    this.speedFactor = 1.0,
    this.level,
  });

  final Operation operation;
  final Difficulty difficulty;
  final int questionCount;

  /// Hệ số tốc độ bay của bóng (1.0 = bình thường).
  final double speedFactor;

  /// Màn chơi trên bản đồ; null nếu là chế độ Luyện tập.
  final LevelRef? level;

  /// Khoá lưu kỷ lục/sao trong [ProgressStore].
  String get slot => level?.slot ?? '${operation.name}.${difficulty.name}';
}

class LevelSpec {
  const LevelSpec(
    this.operation,
    this.difficulty, {
    this.questions = 10,
    this.speed = 1.0,
  });

  final Operation operation;
  final Difficulty difficulty;
  final int questions;
  final double speed;
}

class Island {
  const Island({
    required this.name,
    required this.grade,
    required this.emoji,
    required this.color,
    required this.decor,
    required this.levels,
  });

  final String name;
  final String grade;
  final String emoji;
  final Color color;

  /// Hình trang trí rải trên đảo.
  final List<String> decor;
  final List<LevelSpec> levels;
}

/// Vị trí một màn chơi: đảo thứ [island], màn thứ [index] (đều tính từ 0).
class LevelRef {
  const LevelRef(this.island, this.index);

  final int island;
  final int index;

  Island get islandData => islands[island];
  LevelSpec get spec => islandData.levels[index];
  bool get isBoss => index == islandData.levels.length - 1;
  String get slot => 'level.$island.$index';
  String get title => 'Đảo ${island + 1} · Màn ${index + 1}';

  LevelRef? get previous {
    if (index > 0) return LevelRef(island, index - 1);
    if (island > 0) {
      return LevelRef(island - 1, islands[island - 1].levels.length - 1);
    }
    return null;
  }

  LevelRef? get next {
    if (index < islandData.levels.length - 1) {
      return LevelRef(island, index + 1);
    }
    if (island < islands.length - 1) return LevelRef(island + 1, 0);
    return null;
  }

  GameConfig get config => GameConfig(
        operation: spec.operation,
        difficulty: spec.difficulty,
        questionCount: spec.questions,
        speedFactor: spec.speed,
        level: this,
      );

  @override
  bool operator ==(Object other) =>
      other is LevelRef && other.island == island && other.index == index;

  @override
  int get hashCode => Object.hash(island, index);

  @override
  String toString() => 'LevelRef($island, $index)';
}

const _a = Operation.add;
const _s = Operation.subtract;
const _m = Operation.multiply;
const _d = Operation.divide;
const _x = Operation.mixed;
const _e = Difficulty.easy;
const _md = Difficulty.medium;
const _h = Difficulty.hard;

/// 5 hòn đảo theo lớp học, mỗi đảo 6 màn; màn cuối là màn "trùm".
const islands = <Island>[
  Island(
    name: 'Đảo Kẹo Ngọt',
    grade: 'Lớp 1',
    emoji: '🍭',
    color: Color(0xFFF48FB1),
    decor: ['🍬', '🧁', '🍭', '🍩'],
    levels: [
      LevelSpec(_a, _e, questions: 8),
      LevelSpec(_s, _e, questions: 8),
      LevelSpec(_a, _e, speed: 1.15),
      LevelSpec(_s, _e, speed: 1.15),
      LevelSpec(_x, _e),
      LevelSpec(_x, _e, questions: 12, speed: 1.3),
    ],
  ),
  Island(
    name: 'Đảo Rừng Xanh',
    grade: 'Lớp 2',
    emoji: '🌴',
    color: Color(0xFF81C784),
    decor: ['🌴', '🍄', '🌳', '🌻'],
    levels: [
      LevelSpec(_a, _md),
      LevelSpec(_s, _md),
      LevelSpec(_m, _e),
      LevelSpec(_d, _e),
      LevelSpec(_x, _md),
      LevelSpec(_x, _md, questions: 12, speed: 1.2),
    ],
  ),
  Island(
    name: 'Đảo San Hô',
    grade: 'Lớp 3',
    emoji: '🐚',
    color: Color(0xFF4DD0E1),
    decor: ['🐚', '🐠', '🦀', '🌊'],
    levels: [
      LevelSpec(_m, _md),
      LevelSpec(_d, _md),
      LevelSpec(_m, _md, speed: 1.2),
      LevelSpec(_d, _md, speed: 1.2),
      LevelSpec(_x, _md, speed: 1.2),
      LevelSpec(_x, _md, questions: 12, speed: 1.35),
    ],
  ),
  Island(
    name: 'Đảo Núi Lửa',
    grade: 'Lớp 4',
    emoji: '🌋',
    color: Color(0xFFFF8A65),
    decor: ['🌋', '🔥', '⛰️', '🦖'],
    levels: [
      LevelSpec(_a, _h),
      LevelSpec(_s, _h),
      LevelSpec(_m, _h),
      LevelSpec(_d, _h),
      LevelSpec(_x, _h),
      LevelSpec(_x, _h, questions: 12, speed: 1.2),
    ],
  ),
  Island(
    name: 'Đảo Mây Trời',
    grade: 'Lớp 5',
    emoji: '☁️',
    color: Color(0xFF9FA8DA),
    decor: ['☁️', '🌈', '⭐', '🌙'],
    levels: [
      LevelSpec(_x, _h, speed: 1.1),
      LevelSpec(_x, _h, speed: 1.2),
      LevelSpec(_x, _h, questions: 12, speed: 1.25),
      LevelSpec(_x, _h, questions: 12, speed: 1.3),
      LevelSpec(_x, _h, questions: 14, speed: 1.35),
      LevelSpec(_x, _h, questions: 15, speed: 1.45),
    ],
  ),
];

final List<LevelRef> allLevels = [
  for (var i = 0; i < islands.length; i++)
    for (var j = 0; j < islands[i].levels.length; j++) LevelRef(i, j),
];
