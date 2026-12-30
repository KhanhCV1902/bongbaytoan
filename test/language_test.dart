import 'dart:io';
import 'dart:math';

import 'package:balloon_math/game/levels.dart';
import 'package:balloon_math/game/question.dart';
import 'package:balloon_math/l10n/strings.dart';
import 'package:balloon_math/main.dart';
import 'package:balloon_math/screens/game_screen.dart';
import 'package:balloon_math/screens/map_screen.dart';
import 'package:balloon_math/screens/result_screen.dart';
import 'package:balloon_math/services/progress_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Chữ có dấu tiếng Việt — không được lọt vào bản tiếng Anh.
final _vietnamese = RegExp('[àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộ'
    'ơờớởỡợùúủũụưừứửữựỳýỷỹỵđÀÁẢÃẠĂÂĐÈÉÊÌÍÒÓÔƠÙÚƯỲÝ]');

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Chữ một dòng (nút, nhãn) phải nằm trọn trong khung, không xuống dòng và
/// không bị thu nhỏ quá mức đọc được.
void _expectReadable(WidgetTester tester, String text) {
  final box = tester.renderObject<RenderBox>(find.text(text).first);
  final size = tester.widget<Text>(find.text(text).first).style!.fontSize!;
  expect(box.size.height, lessThan(size * 1.7), reason: '"$text" xuống dòng');
  final scale = tester.getRect(find.text(text).first).height / box.size.height;
  expect(size * scale, greaterThanOrEqualTo(11), reason: '"$text" quá nhỏ');
}

void _expectEnglish(WidgetTester tester) {
  final texts = tester
      .widgetList<RichText>(find.byType(RichText))
      .map((t) => t.text.toPlainText());
  expect(texts, isNotEmpty);
  expect(texts.where(_vietnamese.hasMatch), isEmpty);
}

/// Phông mặc định khi test rộng gấp đôi chữ thật; nạp Roboto (có sẵn trong bộ
/// Flutter) để đo tràn khung đúng như trên máy.
Future<void> _loadRoboto() async {
  final dir = '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final weight in ['regular', 'medium', 'bold', 'black']) {
    final bytes = File('$dir/roboto-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  setUpAll(_loadRoboto);
  setUp(() => ProgressStore.instance = ProgressStore());

  test('máy tiếng Việt dùng tiếng Việt, còn lại dùng tiếng Anh', () {
    for (final tag in ['vi', 'vi-VN', 'VI_vn']) {
      expect(Strings.of(tag), isA<VietnameseStrings>(), reason: tag);
    }
    for (final tag in ['en-US', 'fr', 'ja-JP', 'und', '', 'vie-x']) {
      expect(Strings.of(tag), isA<EnglishStrings>(), reason: tag);
    }
  });

  for (final s in const [EnglishStrings(), VietnameseStrings()]) {
    test('${s.appName}: đủ chữ cho mọi phép tính, độ khó, đảo và số sao', () {
      expect(s.operations.length, Operation.values.length);
      expect(s.difficulties.length, Difficulty.values.length);
      expect(s.difficultyGrades.length, Difficulty.values.length);
      expect(s.islands.length, islands.length);
      expect(s.resultTitles.length, 4);
      expect(s.resultSubtitles.length, 4);
    });

    test('${s.appName}: dấu chia theo ngôn ngữ, kết quả vẫn đúng', () {
      strings = s;
      final gen = QuestionGenerator(Random(1));
      for (var i = 0; i < 200; i++) {
        final q = gen.next(Operation.divide, Difficulty.hard);
        expect(q.symbol, s.divideSign);
        expect(q.answer * q.b, q.a);
      }
    });
  }

  // Màn hình nhỏ nhất còn dùng: chữ tràn khung sẽ làm test báo lỗi.
  for (final size in const [Size(320, 568), Size(360, 640), Size(440, 956)]) {
    group('tiếng Anh ${size.width.toInt()}x${size.height.toInt()}', () {
      void use(WidgetTester tester) {
        strings = const EnglishStrings();
        tester.view.physicalSize = size * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
      }

      testWidgets('trang chủ', (tester) async {
        use(tester);
        await tester.pumpWidget(const BalloonMathApp());
        await _settle(tester);
        expect(find.text('Candy Island · Level 1'), findsOneWidget);
        expect(find.text('PLAY NOW'), findsOneWidget);
        _expectReadable(tester, 'Medium');
        _expectEnglish(tester);
      });

      testWidgets('trang chủ khi đã xong cả 5 đảo', (tester) async {
        use(tester);
        for (final l in allLevels) {
          ProgressStore.instance
              .saveResult(config: l.config, score: 50, stars: 1);
        }
        await tester.pumpWidget(const BalloonMathApp());
        await _settle(tester);
        expect(find.text('Math Champion!'), findsOneWidget);
        _expectEnglish(tester);
      });

      testWidgets('bản đồ và bảng thông tin màn trùm', (tester) async {
        use(tester);
        for (var i = 0; i < 5; i++) {
          ProgressStore.instance
              .saveResult(config: LevelRef(0, i).config, score: 50, stars: 2);
        }
        await tester.pumpWidget(const MaterialApp(home: MapScreen()));
        await _settle(tester);
        _expectEnglish(tester);
        await tester.tap(find.byKey(const ValueKey('map-play')));
        await _settle(tester);
        expect(find.text('Level 6 · Boss'), findsOneWidget);
        expect(find.text('Win to earn the island crown!'), findsOneWidget);
        _expectEnglish(tester);
      });

      testWidgets('màn chơi và bảng tạm dừng', (tester) async {
        use(tester);
        await tester.pumpWidget(MaterialApp(
          home: GameScreen(config: const LevelRef(1, 3).config),
        ));
        await _settle(tester);
        expect(find.text('Question 1/10'), findsOneWidget);
        expect(find.textContaining('÷'), findsOneWidget);
        _expectReadable(tester, strings.tapHint);
        await tester.tap(find.byIcon(Icons.pause_rounded));
        await _settle(tester);
        expect(find.text('Resume'), findsOneWidget);
        _expectEnglish(tester);
      });

      for (final stars in [0, 1, 2, 3]) {
        testWidgets('màn kết quả $stars sao', (tester) async {
          use(tester);
          await tester.pumpWidget(MaterialApp(
            home: ResultScreen(
              config: const LevelRef(3, 5).config,
              score: 150,
              correct: 12,
              total: 12,
              bestCombo: 12,
              stars: stars,
              bestScore: 150,
              isNewRecord: stars > 1,
              newCrownIsland: stars > 0 ? 3 : null,
              newGrandCrown: stars == 3,
            ),
          ));
          await tester.pump(const Duration(seconds: 2));
          _expectReadable(tester, 'Play again');
          _expectEnglish(tester);
        });
      }
    });
  }
}
