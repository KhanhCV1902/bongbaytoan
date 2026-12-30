import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../game/levels.dart';
import '../game/question.dart';
import '../l10n/strings.dart';
import '../services/progress_store.dart';
import '../services/sound_service.dart';
import '../widgets/big_button.dart';
import '../widgets/color_utils.dart';
import '../widgets/crown.dart';
import '../widgets/screen_header.dart';
import 'game_screen.dart';

const _islandHeight = 720.0;

/// Khoảng trống dưới cùng — chừa chỗ cho nút CHƠI NGAY nổi ở đáy màn hình.
const _bottomPad = 130.0;

/// Phần trên cùng: chỗ cho thanh tiêu đề và "đỉnh" vương miện lớn.
const _topPad = 340.0;
const _nodeSize = 66.0;
const _bossSize = 80.0;

double get _mapHeight => _bottomPad + islands.length * _islandHeight + _topPad;

/// Khoảng cách từ đáy bản đồ tới tâm màn [l].
double _nodeYFromBottom(LevelRef l) =>
    _bottomPad + l.island * _islandHeight + 120 + l.index * 95;

double _pathX(double fractionalIndex, int island, double w) =>
    w / 2 + sin(fractionalIndex * 1.2 + island * 1.7) * w * 0.26;

Offset _nodeCenter(LevelRef l, double w) => Offset(
    _pathX(l.index.toDouble(), l.island, w), _mapHeight - _nodeYFromBottom(l));

/// Mở bản đồ: nếu đã có màn bản đồ bên dưới thì quay về đó, nếu không thì mở mới.
void openMap(BuildContext context) {
  var found = false;
  Navigator.of(context).popUntil((route) {
    if (route.settings.name == MapScreen.routeName) {
      found = true;
      return true;
    }
    return route.isFirst;
  });
  if (!found) Navigator.of(context).push(MapScreen.route());
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  static const routeName = 'map';

  static Route<void> route() => MaterialPageRoute(
        settings: const RouteSettings(name: routeName),
        builder: (_) => const MapScreen(),
      );

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  final _scroll = ScrollController();

  ProgressStore get _store => ProgressStore.instance;

  @override
  void initState() {
    super.initState();
    // Tạo ngay trong initState: nếu đã qua hết màn thì build không dùng tới
    // _pulse, và tạo muộn trong dispose() sẽ gây lỗi.
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent());
  }

  @override
  void dispose() {
    _pulse.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Cuộn để màn hiện tại nằm khoảng giữa màn hình.
  void _scrollToCurrent() {
    if (!_scroll.hasClients) return;
    final pos = _scroll.position;
    final target =
        _nodeYFromBottom(_store.currentLevel) - pos.viewportDimension * 0.4;
    _scroll.jumpTo(target.clamp(0.0, pos.maxScrollExtent));
  }

  void _onNodeTap(LevelRef level) {
    if (!_store.isUnlocked(level)) {
      SoundService.instance.play(Sfx.wrong, volume: 0.5);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(strings.levelLocked),
          duration: const Duration(seconds: 2),
        ));
      return;
    }
    SoundService.instance.play(Sfx.click);
    _showLevelSheet(level);
  }

  /// Bảng thông tin màn chơi (dùng chung cho chạm nút màn và nút CHƠI NGAY).
  void _showLevelSheet(LevelRef level) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      // Cao theo nội dung; mặc định bị giới hạn 9/16 nên tràn trên máy nhỏ.
      isScrollControlled: true,
      builder: (_) => _LevelSheet(level: level),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF4FC3F7),
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => Stack(
          children: [
            Positioned.fill(
              child: LayoutBuilder(builder: (context, constraints) {
                final w = min(constraints.maxWidth, 480.0);
                return SingleChildScrollView(
                  controller: _scroll,
                  reverse: true,
                  child: Center(
                    child: SizedBox(
                      width: w,
                      height: _mapHeight,
                      child: _buildMap(w),
                    ),
                  ),
                );
              }),
            ),
            _buildHeader(),
            _buildPlayButton(),
          ],
        ),
      ),
    );
  }

  /// Nút CHƠI NGAY: cuộn tới màn đang chơi và mở bảng thông tin của màn đó.
  Widget _buildPlayButton() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: SizedBox(
                width: double.infinity,
                child: BigButton(
                  key: const ValueKey('map-play'),
                  label: strings.playNow,
                  icon: Icons.play_arrow_rounded,
                  color: const Color(0xFFFF7043),
                  fontSize: 28,
                  onPressed: () {
                    _scrollToCurrent();
                    _showLevelSheet(_store.currentLevel);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF29B6F6), Color(0x0029B6F6)],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: Column(
                  children: [
                    ScreenHeader(
                      title: strings.map,
                      trailing: StarPill(
                        stars: _store.adventureStars,
                        max: ProgressStore.maxAdventureStars,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildCrownTray(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Khay 5 vương miện nhỏ (+ vương miện lớn khi đã đủ 5).
  Widget _buildCrownTray() {
    return Container(
      key: const ValueKey('crown-tray'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0277BD),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CrownRow(
            earned: _store.crowns,
            total: islands.length,
            size: 26,
            spacing: 8,
          ),
          const SizedBox(width: 10),
          Text(
            '${_store.crownCount}/${islands.length}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// Đỉnh bản đồ: vương miện lớn — đích đến của cả hành trình.
  Widget _buildSummit(double w) {
    final grand = _store.hasGrandCrown;
    return Positioned(
      left: 0,
      right: 0,
      top: 150,
      child: Column(
        children: [
          if (grand)
            const GrandCrown(key: ValueKey('map-grand-crown'), size: 96)
          else
            const Opacity(
              opacity: 0.6,
              child: SizedBox(
                width: 130,
                height: 115,
                child: Center(child: CrownIcon(size: 96, earned: false)),
              ),
            ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: grand ? const Color(0xFF6A1B9A) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: grand
                  ? Border.all(color: const Color(0xFFFFD54F), width: 2)
                  : null,
              boxShadow: const [
                BoxShadow(
                    color: Colors.black26, blurRadius: 8, offset: Offset(0, 3)),
              ],
            ),
            child: Text(
              grand ? strings.summitDone : strings.summitGoal,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: grand ? const Color(0xFFFFE082) : kInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap(double w) {
    final current = _store.currentLevel;
    final currentIndex = allLevels.indexOf(current);
    final allCompleted = _store.levelStars(allLevels.last) > 0;
    final children = <Widget>[
      Positioned.fill(
        child: CustomPaint(
          painter: _MapPainter(
            width: w,
            points: [for (final l in allLevels) _nodeCenter(l, w)],
            reachedIndex: allCompleted ? allLevels.length - 1 : currentIndex,
          ),
        ),
      ),
    ];

    for (var i = 0; i < islands.length; i++) {
      children.addAll(_buildIslandDecor(i, w));
      children.add(_buildBanner(i, w));
    }
    children.add(_buildSummit(w));

    Widget? marker;
    for (final level in allLevels) {
      final c = _nodeCenter(level, w);
      final size = level.isBoss ? _bossSize : _nodeSize;
      final isCurrent = level == current && !allCompleted;
      children.add(Positioned(
        left: c.dx - 60,
        top: c.dy - size / 2,
        width: 120,
        child: _LevelNode(
          key: ValueKey('level-${level.island}-${level.index}'),
          level: level,
          size: size,
          unlocked: _store.isUnlocked(level),
          stars: _store.levelStars(level),
          pulse: isCurrent ? _pulse : null,
          onTap: () => _onNodeTap(level),
        ),
      ));
      if (isCurrent) marker = _buildMarker(level, c, size, w);
    }
    // Ghim vẽ sau cùng để luôn nằm trên các nút.
    if (marker != null) children.add(marker);
    return Stack(clipBehavior: Clip.none, children: children);
  }

  /// Ghim "bé đang ở đây" cạnh màn hiện tại, phía không có đường đi tiếp.
  Widget _buildMarker(LevelRef level, Offset c, double nodeSize, double w) {
    const markerSize = 52.0;
    final next = level.next;
    final nextX = next == null ? w : _nodeCenter(next, w).dx;
    final side = nextX > c.dx ? -1 : 1;
    final left = (c.dx + side * (nodeSize / 2 + 26) - markerSize / 2)
        .clamp(4.0, w - markerSize - 4);
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) => Positioned(
        left: left,
        top: c.dy - markerSize + sin(_pulse.value * 2 * pi) * 5,
        child: child!,
      ),
      child: const IgnorePointer(
        child: Icon(
          Icons.location_on_rounded,
          size: markerSize,
          color: Color(0xFFFF5722),
          shadows: [
            Shadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 3)),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildIslandDecor(int island, double w) {
    final data = islands[island];
    final locked = !_store.isUnlocked(LevelRef(island, 0));
    return [
      for (var k = 0; k < data.decor.length; k++)
        () {
          final fromIslandBottom = 160.0 + k * 120;
          final idx = (fromIslandBottom - 120) / 95;
          final pathX = _pathX(idx, island, w);
          final x = pathX > w / 2 ? w * 0.15 : w * 0.85;
          final y = _mapHeight -
              (_bottomPad + island * _islandHeight + fromIslandBottom);
          return Positioned(
            left: x - 20,
            top: y - 20,
            child: IgnorePointer(
              child: Opacity(
                opacity: locked ? 0.35 : 0.95,
                child: Text(data.decor[k],
                    style: const TextStyle(fontSize: 32, height: 1.15)),
              ),
            ),
          );
        }(),
    ];
  }

  Widget _buildBanner(int island, double w) {
    final data = islands[island];
    final locked = !_store.isUnlocked(LevelRef(island, 0));
    final done = _store.completedLevelsOnIsland(island);
    final crowned = _store.hasCrown(island);
    final sectionBottom = _mapHeight - (_bottomPad + island * _islandHeight);
    return Positioned(
      left: 0,
      right: 0,
      top: sectionBottom - 712,
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.fromLTRB(10, 6, 16, 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: data.color, width: 3),
            boxShadow: const [
              BoxShadow(
                  color: Colors.black26, blurRadius: 8, offset: Offset(0, 3)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(data.emoji,
                  style: const TextStyle(fontSize: 26, height: 1.15)),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      data.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: kInk,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      locked
                          ? '${data.grade} · ${strings.islandLocked}'
                          : crowned
                              ? '${data.grade} · ${strings.islandDone}'
                              : '${data.grade} · ${strings.levelsDone(done, data.levels.length)}',
                      maxLines: 2,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.blueGrey,
                      ),
                    ),
                  ],
                ),
              ),
              if (crowned) ...[
                const SizedBox(width: 8),
                CrownIcon(key: ValueKey('island-crown-$island'), size: 30),
              ],
              if (locked) ...[
                const SizedBox(width: 8),
                const Icon(Icons.lock_rounded,
                    color: Colors.blueGrey, size: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Nút một màn chơi trên bản đồ + hàng sao bên dưới.
class _LevelNode extends StatelessWidget {
  const _LevelNode({
    super.key,
    required this.level,
    required this.size,
    required this.unlocked,
    required this.stars,
    required this.onTap,
    this.pulse,
  });

  final LevelRef level;
  final double size;
  final bool unlocked;
  final int stars;
  final VoidCallback onTap;

  /// Có giá trị nếu đây là màn hiện tại (vẽ vòng sáng lan toả).
  final Animation<double>? pulse;

  @override
  Widget build(BuildContext context) {
    final color = level.islandData.color;
    final base = unlocked ? darken(color, 0.12) : const Color(0xFFB0BEC5);
    final circle = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: [lighten(base, 0.12), base],
        ),
        border: Border.all(color: Colors.white, width: 4),
        boxShadow: [
          BoxShadow(
            color: unlocked ? darken(color, 0.35) : const Color(0xFF78909C),
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: unlocked
          ? Text(
              '${level.index + 1}',
              style: TextStyle(
                fontSize: size * 0.42,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                height: 1,
              ),
            )
          : Icon(Icons.lock_rounded, color: Colors.white, size: size * 0.42),
    );

    final p = pulse;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                if (p != null)
                  AnimatedBuilder(
                    animation: p,
                    builder: (context, _) => Transform.scale(
                      scale: 1 + p.value * 0.45,
                      child: Container(
                        width: size,
                        height: size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity((1 - p.value) * 0.6),
                        ),
                      ),
                    ),
                  ),
                circle,
                if (level.isBoss)
                  // Màn trùm: vương miện của đảo — vàng khi đã thắng.
                  Positioned(
                    top: -size * 0.34,
                    child: CrownIcon(size: size * 0.5, earned: stars > 0),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (unlocked)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++)
                  Icon(
                    i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 20,
                    color: i < stars ? const Color(0xFFFFD600) : Colors.white,
                    shadows: const [
                      Shadow(color: Colors.black38, blurRadius: 3)
                    ],
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Bảng thông tin màn chơi trước khi bắt đầu.
class _LevelSheet extends StatelessWidget {
  const _LevelSheet({required this.level});

  final LevelRef level;

  @override
  Widget build(BuildContext context) {
    final spec = level.spec;
    final island = level.islandData;
    final stars = ProgressStore.instance.levelStars(level);
    final best = ProgressStore.instance.levelBestScore(level);
    final opText = spec.operation == Operation.mixed
        ? strings.mixedOperations
        : strings.operationWithSign(
            spec.operation.label, spec.operation.symbol);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.blueGrey.shade100,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: island.color.withOpacity(0.25),
                  ),
                  child: Text(island.emoji,
                      style: const TextStyle(fontSize: 32, height: 1.15)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        level.isBoss
                            ? strings.bossLevel(level.index + 1)
                            : strings.level(level.index + 1),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: kInk,
                        ),
                      ),
                      Text(
                        '${island.name} · ${island.grade}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.blueGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                for (var i = 0; i < 3; i++)
                  Icon(
                    i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 26,
                    color: i < stars
                        ? const Color(0xFFFFB300)
                        : Colors.blueGrey.shade200,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _InfoChip(icon: Icons.calculate_rounded, text: opText),
                _InfoChip(
                    icon: Icons.signal_cellular_alt_rounded,
                    text: spec.difficulty.label),
                _InfoChip(
                    icon: Icons.help_outline_rounded,
                    text: strings.questions(spec.questions)),
                if (spec.speed > 1.0)
                  _InfoChip(
                      icon: Icons.bolt_rounded, text: strings.fastBalloons),
                if (best > 0)
                  _InfoChip(
                      icon: Icons.emoji_events_rounded,
                      text: strings.best(best)),
                if (level.isBoss)
                  _InfoChip(
                    key: const ValueKey('boss-crown-hint'),
                    icon: Icons.workspace_premium_rounded,
                    text: strings.bossHint,
                  ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: BigButton(
                label: strings.play,
                icon: Icons.play_arrow_rounded,
                color: const Color(0xFFFF7043),
                fontSize: 26,
                onPressed: () {
                  final navigator = Navigator.of(context);
                  navigator.pop();
                  navigator.push(MaterialPageRoute(
                    builder: (_) => GameScreen(config: level.config),
                  ));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: Colors.blueGrey),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: kInk,
            ),
          ),
        ],
      ),
    );
  }
}

/// Vẽ biển, các hòn đảo và đường chấm nối các màn.
class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.width,
    required this.points,
    required this.reachedIndex,
  });

  final double width;
  final List<Offset> points;

  /// Đường đi tới màn này được tô sáng.
  final int reachedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF29B6F6), Color(0xFF4FC3F7), Color(0xFF81D4FA)],
        ).createShader(rect),
    );

    // Sóng nước
    final wave = Paint()
      ..color = Colors.white.withOpacity(0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (var y = 30.0, row = 0; y < size.height; y += 70, row++) {
      for (var x = (row.isEven ? 20.0 : 60.0); x < size.width; x += 90) {
        final p = Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(x + 9, y - 7, x + 18, y)
          ..quadraticBezierTo(x + 27, y + 7, x + 36, y);
        canvas.drawPath(p, wave);
      }
    }

    // Các hòn đảo
    for (var i = 0; i < islands.length; i++) {
      final bottom = size.height - (_bottomPad + i * _islandHeight);
      final r =
          Rect.fromLTRB(width * 0.04, bottom - 655, width * 0.96, bottom - 40);
      final color = islands[i].color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(r.inflate(14), const Radius.circular(110)),
        Paint()..color = const Color(0xFFFFE0B2),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(100)),
        Paint()..color = lighten(color, 0.08),
      );
      // Vài chấm hoa văn cho mặt đảo đỡ trơn
      final dot = Paint()..color = Colors.white.withOpacity(0.18);
      final rng = Random(i * 31 + 7);
      for (var k = 0; k < 18; k++) {
        canvas.drawCircle(
          Offset(
            r.left + 40 + rng.nextDouble() * (r.width - 80),
            r.top + 50 + rng.nextDouble() * (r.height - 100),
          ),
          6 + rng.nextDouble() * 10,
          dot,
        );
      }
    }

    // Đường đi
    if (points.length < 2) return;
    final reached = reachedIndex.clamp(0, points.length - 1);
    _dashed(canvas, _smoothPath(points.sublist(reached)),
        Colors.white.withOpacity(0.45));
    if (reached > 0) {
      _dashed(
          canvas, _smoothPath(points.sublist(0, reached + 1)), Colors.white);
    }
  }

  Path _smoothPath(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (pts.length == 1) return path;
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i > 0 ? pts[i - 1] : pts[i];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : p2;
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    return path;
  }

  void _dashed(Canvas canvas, Path path, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    for (final ui.PathMetric m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 24) {
        canvas.drawPath(m.extractPath(d, min(d + 10, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) =>
      oldDelegate.width != width || oldDelegate.reachedIndex != reachedIndex;
}
