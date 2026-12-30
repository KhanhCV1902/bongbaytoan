import 'dart:math';

import 'package:flutter/material.dart';

import '../game/levels.dart';
import '../game/question.dart';
import '../l10n/strings.dart';
import '../services/progress_store.dart';
import '../services/sound_service.dart';
import '../widgets/balloon_shape.dart';
import '../widgets/big_button.dart';
import '../widgets/color_utils.dart';
import '../widgets/crown.dart';
import '../widgets/screen_header.dart';
import '../widgets/sky_background.dart';
import '../widgets/sound_toggles.dart';
import 'game_screen.dart';
import 'map_screen.dart';

/// Màn chính: chọn phép tính + độ khó để chơi, và lối vào Phiêu lưu.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  static const _loopSeconds = 120.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 120),
  )..repeat();

  Operation _operation = Operation.add;
  Difficulty _difficulty = Difficulty.easy;

  double get _time => _controller.value * _loopSeconds;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _select({Operation? op, Difficulty? d}) {
    SoundService.instance.play(Sfx.click);
    setState(() {
      _operation = op ?? _operation;
      _difficulty = d ?? _difficulty;
    });
  }

  void _play() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => GameScreen(
        config: GameConfig(operation: _operation, difficulty: _difficulty),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => CustomPaint(painter: SkyPainter(_time)),
            ),
          ),
          SafeArea(
            // Vừa màn hình thì nút chơi nằm sát đáy; màn hình thấp thì cuộn được.
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                        child: ListenableBuilder(
                          listenable: ProgressStore.instance,
                          builder: (context, _) => _buildContent(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        Row(
          children: [
            StarPill(
              stars: ProgressStore.instance.totalStars,
              max: ProgressStore.maxTotalStars,
            ),
            const Spacer(),
            const SoundToggles(),
          ],
        ),
        // Hai Spacer bằng nhau: cả khối nội dung nằm giữa theo chiều dọc.
        const Spacer(),
        _buildHero(),
        const SizedBox(height: 44),
        _AdventureCard(onTap: () {
          SoundService.instance.play(Sfx.click);
          openMap(context);
        }),
        const SizedBox(height: 32),
        _buildPanel(),
        const Spacer(),
      ],
    );
  }

  /// Tiêu đề với hai quả bóng đung đưa hai bên.
  Widget _buildHero() {
    Widget balloon(Color color, String label, double phase) {
      return AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, sin(_time * 2 + phase) * 5),
          child: Transform.rotate(
            angle: sin(_time * 1.5 + phase) * 0.07,
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        ),
        child: BalloonShape(color: color, label: label, width: 50),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        balloon(const Color(0xFFEF5350), '2', 0),
        const SizedBox(width: 16),
        const Flexible(
          child: FittedBox(fit: BoxFit.scaleDown, child: _Title()),
        ),
        const SizedBox(width: 16),
        balloon(const Color(0xFF29B6F6), '3', 1.6),
      ],
    );
  }

  /// Khối "Luyện tập": tiêu đề, phép tính, độ khó và nút CHƠI NGAY.
  Widget _buildPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_cardRadius),
        boxShadow: const [
          BoxShadow(
              color: Colors.black12, blurRadius: 16, offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PanelTitle(stars: ProgressStore.instance.practiceStars),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final op in Operation.values) ...[
                if (op != Operation.values.first) const SizedBox(width: 10),
                Expanded(
                  child: _OpButton(
                    key: ValueKey('op-${op.name}'),
                    operation: op,
                    selected: op == _operation,
                    onTap: () => _select(op: op),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final d in Difficulty.values) ...[
                if (d != Difficulty.values.first) const SizedBox(width: 10),
                Expanded(
                  child: _Chip(
                    selected: d == _difficulty,
                    color: d.color,
                    onTap: () => _select(d: d),
                    builder: (fg) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _LevelBars(level: d.index + 1, color: fg),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            d.label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 22,
                              height: 1.2,
                              fontWeight: FontWeight.w900,
                              color: fg,
                            ),
                          ),
                        ),
                        _ChipLabel(d.grade, selected: d == _difficulty),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          BigButton(
            label: strings.playNow,
            icon: Icons.play_arrow_rounded,
            color: const Color(0xFFFF7043),
            fontSize: 26,
            onPressed: _play,
          ),
        ],
      ),
    );
  }
}

/// Bo góc chung cho thẻ Phiêu lưu và khối Luyện tập.
const _cardRadius = 26.0;

/// Kích thước icon tròn đầu thẻ — giống nhau ở cả hai thẻ.
const _cardIconSize = 48.0;

/// Tiêu đề khối "Luyện tập" — cùng khuôn với thẻ Phiêu lưu:
/// icon tròn bên trái, tên ở giữa, số sao bên phải.
class _PanelTitle extends StatelessWidget {
  const _PanelTitle({required this.stars});

  final int stars;

  static const _color = Color(0xFF1E88E5);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: _cardIconSize,
          height: _cardIconSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _color.withOpacity(0.14),
          ),
          child:
              const Icon(Icons.track_changes_rounded, color: _color, size: 30),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            strings.practice,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: kInk,
              height: 1.1,
            ),
          ),
        ),
        const Icon(Icons.star_rounded, color: Color(0xFFFFB300), size: 20),
        Text(
          '$stars/${ProgressStore.maxPracticeStars}',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: kInk,
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

class _ChipLabel extends StatelessWidget {
  const _ChipLabel(this.text, {required this.selected});

  final String text;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: selected ? Colors.white : kInk,
        ),
      ),
    );
  }
}

/// Nút tròn chọn phép tính — chỉ có ký hiệu, không có chữ.
class _OpButton extends StatelessWidget {
  const _OpButton({
    super.key,
    required this.operation,
    required this.selected,
    required this.onTap,
  });

  final Operation operation;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = operation.color;
    final fg = selected ? Colors.white : color;
    return Semantics(
      button: true,
      selected: selected,
      label: operation.label,
      child: GestureDetector(
        onTap: onTap,
        child: AspectRatio(
          aspectRatio: 1,
          child: AnimatedScale(
            scale: selected ? 1.06 : 1,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: selected
                    ? RadialGradient(
                        center: const Alignment(-0.35, -0.4),
                        radius: 0.9,
                        colors: [lighten(color, 0.12), color],
                      )
                    : null,
                color: selected ? null : color.withOpacity(0.13),
                border: Border.all(
                  color: selected ? Colors.white : Colors.transparent,
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color:
                        selected ? color.withOpacity(0.45) : Colors.transparent,
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: LayoutBuilder(builder: (context, c) {
                final s = c.biggest.shortestSide;
                return Center(
                  child: operation == Operation.mixed
                      ? Icon(Icons.shuffle_rounded, color: fg, size: s * 0.6)
                      : CustomPaint(
                          size: Size.square(s * 0.48),
                          painter: _SymbolPainter(operation, fg),
                        ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

/// Vẽ ký hiệu + − × : ÷ bằng nét bo tròn để luôn nằm chính giữa nút.
class _SymbolPainter extends CustomPainter {
  _SymbolPainter(this.operation, this.color);

  final Operation operation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final stroke = Paint()
      ..color = color
      ..strokeWidth = s * 0.22
      ..strokeCap = StrokeCap.round;
    final h = s * 0.5 - stroke.strokeWidth / 2;
    switch (operation) {
      case Operation.add:
        canvas.drawLine(c.translate(-h, 0), c.translate(h, 0), stroke);
        canvas.drawLine(c.translate(0, -h), c.translate(0, h), stroke);
      case Operation.subtract:
        canvas.drawLine(c.translate(-h, 0), c.translate(h, 0), stroke);
      case Operation.multiply:
        final d = h * 0.8;
        canvas.drawLine(c.translate(-d, -d), c.translate(d, d), stroke);
        canvas.drawLine(c.translate(-d, d), c.translate(d, -d), stroke);
      case Operation.divide:
        final dot = Paint()..color = color;
        final bar = operation.symbol == '÷';
        final gap = s * (bar ? 0.36 : 0.3);
        final radius = s * (bar ? 0.13 : 0.16);
        canvas.drawCircle(c.translate(0, -gap), radius, dot);
        canvas.drawCircle(c.translate(0, gap), radius, dot);
        if (bar) {
          stroke.strokeWidth = s * 0.17;
          canvas.drawLine(c.translate(-h, 0), c.translate(h, 0), stroke);
        }
      case Operation.mixed:
        break;
    }
  }

  @override
  bool shouldRepaint(_SymbolPainter oldDelegate) =>
      oldDelegate.operation != operation || oldDelegate.color != color;
}

/// Biểu tượng cột tăng dần (1–3 vạch) thể hiện độ khó.
class _LevelBars extends StatelessWidget {
  const _LevelBars({required this.level, required this.color});

  final int level;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Container(
            width: 6,
            height: 7.0 + i * 5,
            decoration: BoxDecoration(
              color: i < level ? color : color.withOpacity(0.25),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ],
      ],
    );
  }
}

/// Ô lựa chọn: chưa chọn thì nền nhạt cùng màu, đã chọn thì tô đậm và nổi lên.
class _Chip extends StatelessWidget {
  const _Chip({
    required this.selected,
    required this.color,
    required this.onTap,
    required this.builder,
  });

  final bool selected;
  final Color color;
  final VoidCallback onTap;
  final Widget Function(Color fg) builder;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        transform: Matrix4.translationValues(0, selected ? -3 : 0, 0),
        decoration: BoxDecoration(
          color: selected ? color : color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: selected ? darken(color, 0.18) : Colors.transparent,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: builder(selected ? Colors.white : color),
      ),
    );
  }
}

/// Thẻ "Phiêu lưu": đảo + màn đang chơi, vương miện, tiến độ sao.
/// Chinh phục cả 5 đảo thì thẻ đổi sang nền hoàng gia với vương miện lớn.
class _AdventureCard extends StatelessWidget {
  const _AdventureCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final store = ProgressStore.instance;
    final level = store.currentLevel;
    final island = level.islandData;
    final grand = store.hasGrandCrown;

    final decoration = grand
        ? BoxDecoration(
            borderRadius: BorderRadius.circular(_cardRadius),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF8E24AA), Color(0xFF4527A0)],
            ),
            border: Border.all(color: const Color(0xFFFFD54F), width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x99FFC107),
                blurRadius: 18,
                offset: Offset(0, 4),
              ),
            ],
          )
        : BoxDecoration(
            borderRadius: BorderRadius.circular(_cardRadius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [lighten(island.color, 0.02), darken(island.color, 0.22)],
            ),
            boxShadow: [
              BoxShadow(
                color: darken(island.color, 0.35).withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          );

    final lead = grand
        ? const GrandCrown(key: ValueKey('grand-crown'), size: 50)
        : Container(
            width: _cardIconSize,
            height: _cardIconSize,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: Text(island.emoji,
                style: const TextStyle(fontSize: 28, height: 1.15)),
          );

    return GestureDetector(
      key: const ValueKey('menu-adventure'),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.fromLTRB(grand ? 6 : 14, 14, 6, 14),
        decoration: decoration,
        child: Row(
          children: [
            lead,
            SizedBox(width: grand ? 6 : 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    grand ? strings.mathKing : strings.adventure,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: grand ? const Color(0xFFFFE082) : Colors.white,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    grand
                        ? strings.allIslandsDone
                        : '${island.name} · ${strings.level(level.index + 1)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      // Tự co nhỏ trên màn hình hẹp để không tràn.
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: CrownRow(
                              earned: store.crowns,
                              total: islands.length,
                              size: 21,
                              spacing: 5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.star_rounded,
                          color: Color(0xFFFFEB3B), size: 18),
                      Text(
                        '${store.adventureStars}/${ProgressStore.maxAdventureStars}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: Colors.white, size: 30),
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 44,
      height: 1.05,
      fontWeight: FontWeight.w900,
    );
    final text = strings.titleLines;
    return Stack(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 8
              ..strokeJoin = StrokeJoin.round
              ..color = const Color(0xFF0D47A1),
          ),
        ),
        Text(
          text,
          textAlign: TextAlign.center,
          style: style.copyWith(color: const Color(0xFFFFEB3B)),
        ),
      ],
    );
  }
}
