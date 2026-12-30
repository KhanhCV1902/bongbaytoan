import 'dart:math';

import 'package:balloon_math/game/balloon_model.dart';
import 'package:balloon_math/game/levels.dart';
import 'package:balloon_math/game/question.dart';
import 'package:balloon_math/l10n/strings.dart';
import 'package:balloon_math/main.dart';
import 'package:balloon_math/screens/game_screen.dart';
import 'package:balloon_math/screens/map_screen.dart';
import 'package:balloon_math/screens/result_screen.dart';
import 'package:balloon_math/services/progress_store.dart';
import 'package:balloon_math/services/sound_service.dart';
import 'package:balloon_math/widgets/balloon_shape.dart';
import 'package:balloon_math/widgets/big_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Tự động chạm đúng bóng cho tới khi trả lời đủ [count] câu.
Future<void> _autoPlay(WidgetTester tester, int count) async {
  var answered = 0;
  for (var frame = 0; frame < 3000 && answered < count; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
    final correct = find.byWidgetPredicate((w) =>
        w is GameBalloon &&
        w.model.isCorrect &&
        w.model.state == BalloonState.flying);
    if (correct.evaluate().isEmpty) continue;
    final model = (correct.evaluate().first.widget as GameBalloon).model;
    // Chờ bóng bay hẳn vào màn hình rồi mới chạm.
    if (model.y > 400) continue;
    await tester.tap(correct.first, warnIfMissed: false);
    answered++;
  }
  expect(answered, count);
  for (var i = 0; i < 120; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.pump(const Duration(seconds: 2));
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  setUp(() {
    ProgressStore.instance = ProgressStore();
    strings = const VietnameseStrings();
  });

  group('QuestionGenerator', () {
    final gen = QuestionGenerator(Random(42));

    test('đáp án luôn đúng và không âm', () {
      for (final op in Operation.values) {
        for (final d in Difficulty.values) {
          for (var i = 0; i < 300; i++) {
            final q = gen.next(op, d);
            final expected = switch (q.symbol) {
              '+' => q.a + q.b,
              '−' => q.a - q.b,
              '×' => q.a * q.b,
              ':' => q.a ~/ q.b,
              _ => throw StateError('unknown ${q.symbol}'),
            };
            expect(q.answer, expected, reason: q.prompt);
            expect(q.answer, greaterThanOrEqualTo(0), reason: q.prompt);
            if (q.symbol == ':') expect(q.a % q.b, 0, reason: q.prompt);
          }
        }
      }
    });

    test('phạm vi số phù hợp độ khó', () {
      for (var i = 0; i < 300; i++) {
        final q = gen.next(Operation.add, Difficulty.easy);
        expect(q.answer, lessThanOrEqualTo(10));
        final h = gen.next(Operation.subtract, Difficulty.hard);
        expect(h.a, lessThanOrEqualTo(100));
      }
    });

    test('lựa chọn: đủ số lượng, không trùng, chứa đúng 1 đáp án đúng', () {
      for (var answer = 0; answer <= 100; answer++) {
        for (final count in [3, 4, 5]) {
          final opts = gen.options(answer, count);
          expect(opts.length, count);
          expect(opts.toSet().length, count);
          expect(opts.where((o) => o == answer).length, 1);
          expect(opts.every((o) => o >= 0), isTrue);
        }
      }
    });
  });

  test('bản đồ: 30 màn nối liền nhau qua next/previous', () {
    expect(allLevels.length, 30);
    expect(allLevels.first.previous, isNull);
    expect(allLevels.last.next, isNull);
    for (var i = 0; i < allLevels.length - 1; i++) {
      expect(allLevels[i].next, allLevels[i + 1]);
      expect(allLevels[i + 1].previous, allLevels[i]);
    }
    for (final l in allLevels) {
      expect(l.config.level, l);
      expect(l.spec.questions, inInclusiveRange(8, 15));
    }
    expect(allLevels.where((l) => l.isBoss).length, islands.length);
  });

  group('ProgressStore', () {
    test('tính sao', () {
      expect(starsFor(completed: false, mistakes: 0), 0);
      expect(starsFor(completed: true, mistakes: 0), 3);
      expect(starsFor(completed: true, mistakes: 2), 2);
      expect(starsFor(completed: true, mistakes: 3), 1);
    });

    test('mở khoá màn theo thứ tự và xác định màn hiện tại', () {
      final store = ProgressStore();
      const l0 = LevelRef(0, 0);
      const l1 = LevelRef(0, 1);
      expect(store.isUnlocked(l0), isTrue);
      expect(store.isUnlocked(l1), isFalse);
      expect(store.currentLevel, l0);

      // Thua (0 sao) không mở màn sau.
      store.saveResult(config: l0.config, score: 30, stars: 0);
      expect(store.isUnlocked(l1), isFalse);

      store.saveResult(config: l0.config, score: 80, stars: 2);
      expect(store.isUnlocked(l1), isTrue);
      expect(store.currentLevel, l1);
      expect(store.adventureStars, 2);
      expect(store.practiceStars, 0);

      // Qua hết đảo 1 → mở đảo 2.
      for (var i = 1; i < 6; i++) {
        store.saveResult(config: LevelRef(0, i).config, score: 50, stars: 1);
      }
      expect(store.completedLevelsOnIsland(0), 6);
      expect(store.isUnlocked(const LevelRef(1, 0)), isTrue);
      expect(store.currentLevel, const LevelRef(1, 0));
    });

    test('lưu xuống máy và đọc lại được sau khi mở lại app', () async {
      SharedPreferences.setMockInitialValues({});
      final store = ProgressStore();
      await store.load();
      expect(store.musicOn, isTrue);

      const practice =
          GameConfig(operation: Operation.add, difficulty: Difficulty.easy);
      store.saveResult(config: practice, score: 120, stars: 2);
      final r = store.saveResult(config: practice, score: 90, stars: 3);
      expect(r.isNewRecord, isFalse);
      expect(r.previousBest, 120);
      expect(r.isNewStars, isTrue);
      store.saveResult(
          config: const LevelRef(0, 0).config, score: 70, stars: 3);
      store.musicOn = false;

      final reopened = ProgressStore();
      await reopened.load();
      expect(reopened.bestScore(Operation.add, Difficulty.easy), 120);
      expect(reopened.bestStars(Operation.add, Difficulty.easy), 3);
      expect(reopened.levelStars(const LevelRef(0, 0)), 3);
      expect(reopened.levelBestScore(const LevelRef(0, 0)), 70);
      expect(reopened.totalStars, 6);
      expect(reopened.musicOn, isFalse);
      expect(reopened.sfxOn, isTrue);
    });
  });

  testWidgets('trang chủ: chọn phép tính/độ khó rồi vào màn chơi',
      (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(const BalloonMathApp());
    await tester.pump();
    expect(find.text('CHƠI NGAY'), findsOneWidget);
    expect(find.text('Luyện tập'), findsOneWidget);
    expect(find.text('Phiêu lưu'), findsOneWidget);
    expect(find.text('Đảo Kẹo Ngọt · Màn 1'), findsOneWidget);
    expect(find.byKey(const ValueKey('op-multiply')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('op-subtract')));
    await tester.tap(find.text('Khó'));
    await tester.pump();
    // Phần kỷ lục đã bỏ khỏi trang chủ.
    expect(find.text('Chưa có kỷ lục'), findsNothing);

    final play = find.widgetWithText(BigButton, 'CHƠI NGAY');
    await tester.ensureVisible(play);
    await tester.pump();
    await tester.tap(play);
    await _settle(tester);
    expect(find.text('Câu 1/15'), findsOneWidget);
    final game = tester.widget<GameScreen>(find.byType(GameScreen));
    expect(game.config.operation, Operation.subtract);
    expect(game.config.difficulty, Difficulty.hard);
  });

  testWidgets('trang chủ: thẻ Phiêu lưu mở bản đồ', (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(const BalloonMathApp());
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('menu-adventure')));
    await _settle(tester);
    expect(find.byType(MapScreen), findsOneWidget);
    expect(find.text('Bản đồ'), findsOneWidget);
  });

  testWidgets('chơi qua màn 1 → 3 sao, sang màn tiếp theo', (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(MaterialApp(
      home: GameScreen(config: const LevelRef(0, 0).config),
    ));
    await _autoPlay(tester, 8);

    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text('Xuất sắc!'), findsOneWidget);
    expect(find.text('8/8'), findsOneWidget);
    final store = ProgressStore.instance;
    expect(store.levelStars(const LevelRef(0, 0)), 3);
    expect(store.isUnlocked(const LevelRef(0, 1)), isTrue);

    await tester.ensureVisible(find.text('Màn tiếp theo'));
    await tester.tap(find.text('Màn tiếp theo'));
    await _settle(tester);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.text('Câu 1/8'), findsOneWidget);
  });

  testWidgets('bản đồ: màn đã mở hiện bảng thông tin, màn khoá báo nhắc',
      (tester) async {
    _phoneSize(tester);
    ProgressStore.instance
        .saveResult(config: const LevelRef(0, 0).config, score: 90, stars: 3);
    await tester.pumpWidget(const MaterialApp(home: MapScreen()));
    await _settle(tester);

    expect(find.text('Đảo Kẹo Ngọt'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('level-0-2')));
    await _settle(tester);
    expect(find.text('Hãy qua màn trước để mở màn này nhé!'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('level-0-1')));
    await _settle(tester);
    expect(find.text('Màn 2'), findsOneWidget);
    expect(find.text('CHƠI'), findsOneWidget);

    await tester.tap(find.text('CHƠI'));
    await _settle(tester);
    expect(find.byType(GameScreen), findsOneWidget);
  });

  testWidgets('bản đồ: nút CHƠI NGAY mở thông tin màn đang chơi',
      (tester) async {
    _phoneSize(tester);
    final store = ProgressStore.instance;
    for (var i = 0; i < 3; i++) {
      store.saveResult(config: LevelRef(0, i).config, score: 50, stars: 2);
    }
    await tester.pumpWidget(const MaterialApp(home: MapScreen()));
    await _settle(tester);

    await tester.tap(find.byKey(const ValueKey('map-play')));
    await _settle(tester);
    expect(find.text('Màn 4'), findsOneWidget);
    expect(find.text('Đảo Kẹo Ngọt · Lớp 1'), findsOneWidget);
    expect(find.text('CHƠI'), findsOneWidget);

    await tester.tap(find.text('CHƠI'));
    await _settle(tester);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.text('Câu 1/10'), findsOneWidget);
  });

  testWidgets('trang chủ hiện tiến độ phiêu lưu đã lưu', (tester) async {
    _phoneSize(tester);
    ProgressStore.instance
        .saveResult(config: const LevelRef(0, 0).config, score: 90, stars: 3);

    await tester.pumpWidget(const BalloonMathApp());
    await tester.pump();
    expect(find.text('Đảo Kẹo Ngọt · Màn 2'), findsOneWidget);
    expect(find.text('3/${ProgressStore.maxTotalStars}'), findsOneWidget);
    expect(find.text('3/${ProgressStore.maxAdventureStars}'), findsOneWidget);
    expect(find.byKey(const ValueKey('grand-crown')), findsNothing);
  });

  testWidgets(
      'màn kết quả trên màn hình thấp: nút luôn hiện đủ, '
      'thẻ vương miện nằm trong tầm nhìn', (tester) async {
    tester.view.physicalSize = const Size(360, 640) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: ResultScreen(
        config: const LevelRef(1, 5).config,
        score: 150,
        correct: 12,
        total: 12,
        bestCombo: 12,
        stars: 3,
        bestScore: 150,
        isNewRecord: true,
        newCrownIsland: 1,
      ),
    ));
    await tester.pump(const Duration(seconds: 2));

    const screen = Rect.fromLTWH(0, 0, 360, 640);
    final buttons =
        tester.getRect(find.byKey(const ValueKey('result-buttons')));
    expect(screen.contains(buttons.topLeft), isTrue);
    expect(buttons.bottom, lessThanOrEqualTo(640));
    final next = tester.getRect(find.text('Màn tiếp theo'));
    expect(next.bottom, lessThanOrEqualTo(640));

    final crown = tester.getRect(find.byKey(const ValueKey('reward-crown')));
    expect(crown.top, lessThan(buttons.top));

    await tester.tap(find.text('Màn tiếp theo'));
    await _settle(tester);
    expect(find.byType(GameScreen), findsOneWidget);
  });

  group('Âm thanh', () {
    testWidgets('web: chỉ nạp trình phát sau lần chạm đầu tiên (một lần)',
        (tester) async {
      var loads = 0;
      final sound = SoundService(
        deferUntilGesture: true,
        loader: () async => loads++,
      );
      await sound.init();
      await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: Center(child: Text('chạm')))));
      expect(loads, 0);
      expect(sound.isReady, isFalse);

      await tester.tap(find.text('chạm'));
      await tester.pump();
      expect(loads, 1);
      expect(sound.isReady, isTrue);

      await tester.tap(find.text('chạm'));
      await tester.pump();
      await sound.init();
      expect(loads, 1);
    });

    testWidgets('Android/iOS: nạp sẵn ngay khi mở app', (tester) async {
      var loads = 0;
      final sound = SoundService(
        deferUntilGesture: false,
        loader: () async => loads++,
      );
      await sound.init();
      expect(loads, 1);
      expect(sound.isReady, isTrue);
    });
  });

  group('Vương miện', () {
    test('qua hết 1 đảo → vương miện nhỏ; đủ 5 đảo → vương miện lớn', () {
      final store = ProgressStore();
      expect(store.crownCount, 0);

      SaveResult? last;
      for (final l in allLevels.where((l) => l.island == 0)) {
        expect(last?.newCrownIsland, isNull);
        last = store.saveResult(config: l.config, score: 50, stars: 1);
      }
      expect(last!.newCrownIsland, 0);
      expect(last.newGrandCrown, isFalse);
      expect(store.crowns, [true, false, false, false, false]);

      // Chơi lại màn trùm không nhận thêm vương miện.
      final again = store.saveResult(
          config: const LevelRef(0, 5).config, score: 90, stars: 3);
      expect(again.newCrownIsland, isNull);

      for (final l in allLevels.where((l) => l.island > 0)) {
        last = store.saveResult(config: l.config, score: 50, stars: 1);
      }
      expect(last!.newCrownIsland, 4);
      expect(last.newGrandCrown, isTrue);
      expect(store.crownCount, 5);
      expect(store.hasGrandCrown, isTrue);
    });

    testWidgets('hạ màn trùm → màn kết quả trao vương miện đảo',
        (tester) async {
      _phoneSize(tester);
      final store = ProgressStore.instance;
      for (var i = 0; i < 5; i++) {
        store.saveResult(config: LevelRef(0, i).config, score: 50, stars: 3);
      }
      await tester.pumpWidget(MaterialApp(
        home: GameScreen(config: const LevelRef(0, 5).config),
      ));
      await _autoPlay(tester, 12);

      expect(find.byKey(const ValueKey('reward-crown')), findsOneWidget);
      expect(find.text('Nhận vương miện Đảo Kẹo Ngọt!'), findsOneWidget);
      expect(store.hasCrown(0), isTrue);
    });

    testWidgets(
        'bản đồ hiện khay vương miện và vương miện trên đảo đã chinh phục',
        (tester) async {
      _phoneSize(tester);
      final store = ProgressStore.instance;
      for (final l in allLevels.where((l) => l.island == 0)) {
        store.saveResult(config: l.config, score: 50, stars: 2);
      }
      await tester.pumpWidget(const MaterialApp(home: MapScreen()));
      await _settle(tester);
      expect(find.byKey(const ValueKey('crown-tray')), findsOneWidget);
      expect(find.text('1/5'), findsOneWidget);
      expect(find.text('Lớp 1 · Đã chinh phục!'), findsOneWidget);
    });

    testWidgets(
        'đủ 5 đảo → đỉnh bản đồ hiện vương miện lớn, rời bản đồ không lỗi',
        (tester) async {
      _phoneSize(tester);
      final store = ProgressStore.instance;
      for (final l in allLevels) {
        store.saveResult(config: l.config, score: 50, stars: 1);
      }
      await tester.pumpWidget(const MaterialApp(home: MapScreen()));
      await _settle(tester);
      expect(find.byKey(const ValueKey('map-grand-crown')), findsOneWidget);
      expect(find.text('5/5'), findsOneWidget);

      // Trước đây: rời bản đồ khi đã qua hết màn gây lỗi ở dispose().
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });

    testWidgets('đủ 5 đảo → thẻ Phiêu lưu ở trang chủ hiện vương miện lớn',
        (tester) async {
      _phoneSize(tester);
      final store = ProgressStore.instance;
      for (final l in allLevels) {
        store.saveResult(config: l.config, score: 50, stars: 1);
      }
      await tester.pumpWidget(const BalloonMathApp());
      await _settle(tester);
      expect(find.byKey(const ValueKey('grand-crown')), findsOneWidget);
      expect(find.text('Vua Toán Học!'), findsOneWidget);
      expect(find.text('Đã chinh phục cả 5 hòn đảo'), findsOneWidget);
    });
  });
}
