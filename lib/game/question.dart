import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n/strings.dart';

/// Phép tính mà bé chọn để luyện.
enum Operation {
  add('+', Color(0xFFFF7043)),
  subtract('−', Color(0xFF42A5F5)),
  multiply('×', Color(0xFF66BB6A)),
  divide(':', Color(0xFFAB47BC)),
  mixed('★', Color(0xFFFFA000));

  const Operation(this._symbol, this.color);

  final String _symbol;
  final Color color;

  String get label => strings.operations[index];

  /// Dấu của phép tính; dấu chia viết theo sách giáo khoa của từng ngôn ngữ.
  String get symbol => this == divide ? strings.divideSign : _symbol;
}

/// Độ khó: quyết định phạm vi số, số bóng và tốc độ bay.
enum Difficulty {
  easy(3, 9.0, Color(0xFF43A047)),
  medium(4, 7.5, Color(0xFFFB8C00)),
  hard(5, 6.0, Color(0xFFE53935));

  const Difficulty(
    this.balloonCount,
    this.riseSeconds,
    this.color,
  );

  String get label => strings.difficulties[index];
  String get grade => strings.difficultyGrades[index];

  /// Số bóng xuất hiện mỗi câu (1 đúng, còn lại là đáp án nhiễu).
  final int balloonCount;

  /// Thời gian (giây) để một quả bóng bay hết chiều cao màn hình.
  final double riseSeconds;
  final Color color;
}

class Question {
  const Question(this.a, this.b, this.symbol, this.answer);

  final int a;
  final int b;
  final String symbol;
  final int answer;

  String get prompt => '$a $symbol $b';
}

class QuestionGenerator {
  QuestionGenerator([Random? random]) : _rng = random ?? Random();

  final Random _rng;
  String? _lastPrompt;

  /// Sinh câu hỏi mới, tránh lặp lại đúng câu vừa hỏi.
  Question next(Operation op, Difficulty d) {
    var q = _make(op, d);
    for (var i = 0; i < 20 && q.prompt == _lastPrompt; i++) {
      q = _make(op, d);
    }
    _lastPrompt = q.prompt;
    return q;
  }

  /// Danh sách [count] đáp án (đã xáo trộn), chứa đúng một đáp án [answer].
  /// Đáp án nhiễu được chọn "gần giống" đáp án đúng để bé phải tính thật.
  List<int> options(int answer, int count) {
    final result = <int>{answer};
    final candidates = <int>[
      answer + 1,
      answer - 1,
      answer + 2,
      answer - 2,
      answer + 3,
      answer - 3,
    ];
    if (answer >= 10) {
      candidates.addAll([answer + 10, answer - 10]);
      final reversed = int.parse(answer.toString().split('').reversed.join());
      if (reversed != answer) candidates.add(reversed);
    }
    candidates.shuffle(_rng);
    for (final c in candidates) {
      if (result.length >= count) break;
      if (c >= 0) result.add(c);
    }
    var guard = 0;
    while (result.length < count && guard++ < 200) {
      result.add(_rng.nextInt(answer + 10));
    }
    return result.toList()..shuffle(_rng);
  }

  Question _make(Operation op, Difficulty d) {
    final actual = op == Operation.mixed ? _pickMixed(d) : op;
    switch (actual) {
      case Operation.add:
        return _add(d);
      case Operation.subtract:
        return _subtract(d);
      case Operation.multiply:
        return _multiply(d);
      case Operation.divide:
        return _divide(d);
      case Operation.mixed:
        return _add(d);
    }
  }

  Operation _pickMixed(Difficulty d) {
    final ops = d == Difficulty.easy
        ? const [Operation.add, Operation.subtract]
        : const [
            Operation.add,
            Operation.subtract,
            Operation.multiply,
            Operation.divide,
          ];
    return ops[_rng.nextInt(ops.length)];
  }

  int _range(int min, int max) => min + _rng.nextInt(max - min + 1);

  Question _add(Difficulty d) {
    final (minSum, maxSum) = switch (d) {
      Difficulty.easy => (2, 10),
      Difficulty.medium => (6, 20),
      Difficulty.hard => (20, 100),
    };
    final total = _range(minSum, maxSum);
    final a = _range(1, total - 1);
    return Question(a, total - a, '+', total);
  }

  Question _subtract(Difficulty d) {
    final (minA, maxA) = switch (d) {
      Difficulty.easy => (2, 10),
      Difficulty.medium => (6, 20),
      Difficulty.hard => (20, 100),
    };
    final a = _range(minA, maxA);
    final b = _range(1, a - 1);
    return Question(a, b, '−', a - b);
  }

  (int, int) _tableAndFactor(Difficulty d) {
    return switch (d) {
      Difficulty.easy => (const [2, 3, 5][_rng.nextInt(3)], _range(1, 5)),
      Difficulty.medium => (_range(2, 5), _range(1, 10)),
      Difficulty.hard => (_range(2, 9), _range(2, 10)),
    };
  }

  Question _multiply(Difficulty d) {
    final (t, k) = _tableAndFactor(d);
    return _rng.nextBool()
        ? Question(t, k, '×', t * k)
        : Question(k, t, '×', t * k);
  }

  Question _divide(Difficulty d) {
    final (t, k) = _tableAndFactor(d);
    return Question(t * k, t, strings.divideSign, k);
  }
}
