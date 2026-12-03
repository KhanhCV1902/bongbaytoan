import 'package:flutter/material.dart';

import '../game/levels.dart';
import '../services/progress_store.dart';
import '../services/sound_service.dart';
import '../widgets/big_button.dart';
import '../widgets/color_utils.dart';
import '../widgets/crown.dart';
import '../widgets/sky_background.dart';
import 'game_screen.dart';
import 'map_screen.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.config,
    required this.score,
    required this.correct,
    required this.total,
    required this.bestCombo,
    required this.stars,
    required this.bestScore,
    required this.isNewRecord,
    this.newCrownIsland,
    this.newGrandCrown = false,
  });

  final GameConfig config;
  final int score;
  final int correct;
  final int total;
  final int bestCombo;
  final int stars;

  /// Kỷ lục của chế độ/màn này (đã tính cả lượt vừa chơi).
  final int bestScore;
  final bool isNewRecord;

  /// Đảo vừa chinh phục (nhận vương miện nhỏ) trong lượt này, nếu có.
  final int? newCrownIsland;

  /// Vừa chinh phục đủ 5 đảo → nhận vương miện lớn.
  final bool newGrandCrown;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..forward();

  LevelRef? get _level => widget.config.level;
  bool get _passed => widget.stars > 0;

  @override
  void initState() {
    super.initState();
    SoundService.instance.play(_passed ? Sfx.win : Sfx.lose);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _title => switch (widget.stars) {
        3 => 'Xuất sắc!',
        2 => 'Giỏi lắm!',
        1 => 'Hoàn thành rồi!',
        _ => 'Cố lên nhé!',
      };

  String get _subtitle {
    final level = _level;
    if (level != null && !_passed) {
      return 'Cần ít nhất 1 ⭐ để mở màn tiếp theo. Thử lại nhé!';
    }
    if (level != null && level.next == null) {
      return 'Bé đã chinh phục toàn bộ bản đồ! 🎉';
    }
    if (level != null && level.isBoss) {
      return 'Hạ màn trùm rồi! Sang đảo mới thôi!';
    }
    return switch (widget.stars) {
      3 => 'Không sai câu nào. Bé là siêu sao toán học!',
      2 => 'Gần như hoàn hảo rồi đó!',
      1 => 'Luyện thêm chút nữa để được 3 sao nha!',
      _ => 'Hết tim mất rồi. Mình chơi lại nhé!',
    };
  }

  void _play(GameConfig config) {
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => GameScreen(config: config),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final level = _level;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: SkyPainter(0))),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: const [
                        BoxShadow(
                            color: Colors.black26,
                            blurRadius: 16,
                            offset: Offset(0, 6)),
                      ],
                    ),
                    // Thẻ co theo nội dung. Nếu màn hình quá thấp, chỉ phần
                    // thông tin cuộn — các nút luôn nằm cố định ở đáy thẻ.
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                            child: Column(
                              children: [
                                if (level != null) ...[
                                  _LevelTag(level: level),
                                  const SizedBox(height: 6),
                                ],
                                _buildStars(),
                                const SizedBox(height: 4),
                                Text(
                                  _title,
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w900,
                                    color: kInk,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _subtitle,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.blueGrey,
                                  ),
                                ),
                                // Phần thưởng vương miện đặt ngay dưới lời khen để luôn
                                // được nhìn thấy, kể cả trên màn hình thấp.
                                if (widget.newCrownIsland != null) ...[
                                  const SizedBox(height: 12),
                                  _buildCrownReward(),
                                ],
                                const SizedBox(height: 12),
                                _buildRecordBadge(),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    _Stat(
                                      icon: Icons.star_rounded,
                                      color: const Color(0xFFFFB300),
                                      value: '${widget.score}',
                                      label: 'Điểm',
                                    ),
                                    _Stat(
                                      icon: Icons.check_circle_rounded,
                                      color: const Color(0xFF43A047),
                                      value:
                                          '${widget.correct}/${widget.total}',
                                      label: 'Câu đúng',
                                    ),
                                    _Stat(
                                      icon: Icons.local_fire_department_rounded,
                                      color: const Color(0xFFFF7043),
                                      value: 'x${widget.bestCombo}',
                                      label: 'Chuỗi đúng',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          key: const ValueKey('result-buttons'),
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: _buildButtons(),
                          ),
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

  List<Widget> _buildButtons() {
    final level = _level;
    final next = level?.next;

    Widget primary(String label, IconData icon, VoidCallback onTap) => SizedBox(
          width: double.infinity,
          child: BigButton(
            label: label,
            icon: icon,
            color: const Color(0xFF43A047),
            onPressed: onTap,
          ),
        );

    Widget secondary(
            String label, IconData icon, Color color, VoidCallback onTap) =>
        Expanded(
          child: BigButton(
            label: label,
            icon: icon,
            color: color,
            fontSize: 18,
            onPressed: onTap,
          ),
        );

    if (level == null) {
      return [
        primary('Chơi lại', Icons.refresh_rounded, () => _play(widget.config)),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: BigButton(
            label: 'Quay lại',
            icon: Icons.arrow_back_rounded,
            color: const Color(0xFF1E88E5),
            fontSize: 20,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ];
    }

    final canGoNext = _passed && next != null;
    return [
      if (canGoNext)
        primary('Màn tiếp theo', Icons.arrow_forward_rounded,
            () => _play(next.config))
      else
        primary('Chơi lại', Icons.refresh_rounded, () => _play(widget.config)),
      const SizedBox(height: 10),
      Row(
        children: [
          if (canGoNext) ...[
            secondary('Chơi lại', Icons.refresh_rounded,
                const Color(0xFFFB8C00), () => _play(widget.config)),
            const SizedBox(width: 10),
          ],
          secondary('Bản đồ', Icons.map_rounded, const Color(0xFF1E88E5),
              () => openMap(context)),
        ],
      ),
    ];
  }

  /// Thẻ phần thưởng: vương miện nhỏ của đảo, hoặc vương miện lớn khi đủ 5 đảo.
  Widget _buildCrownReward() {
    final grand = widget.newGrandCrown;
    final island = islands[widget.newCrownIsland!];
    final crowns = ProgressStore.instance.crowns;
    return ScaleTransition(
      scale: CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.55, 1, curve: Curves.elasticOut),
      ),
      child: Container(
        key: ValueKey(grand ? 'reward-grand-crown' : 'reward-crown'),
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: grand
                ? const [Color(0xFF8E24AA), Color(0xFF4527A0)]
                : const [Color(0xFFFFF8E1), Color(0xFFFFECB3)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: grand ? const Color(0xFFFFD54F) : const Color(0xFFFFCA28),
            width: grand ? 3 : 2,
          ),
        ),
        // Xếp ngang (vương miện trái, chữ phải) để thẻ thấp, vừa màn hình nhỏ.
        child: Row(
          children: [
            if (grand)
              const GrandCrown(size: 58)
            else
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: CrownIcon(size: 56),
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    grand
                        ? 'VƯƠNG MIỆN LỚN!'
                        : 'Nhận vương miện ${island.name}!',
                    style: TextStyle(
                      fontSize: grand ? 20 : 17,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                      color: grand
                          ? const Color(0xFFFFE082)
                          : const Color(0xFFE65100),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (grand)
                    const Text(
                      'Chinh phục cả 5 đảo — Vua Toán Học!',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    )
                  else
                    CrownRow(
                      earned: crowns,
                      total: islands.length,
                      size: 22,
                      spacing: 5,
                      onLight: true,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordBadge() {
    final isNew = widget.isNewRecord;
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isNew ? const Color(0xFFFFF3E0) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isNew ? const Color(0xFFFFB300) : Colors.blueGrey.shade100,
          width: 2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.emoji_events_rounded,
            color: isNew ? const Color(0xFFFFA000) : Colors.blueGrey,
            size: 24,
          ),
          const SizedBox(width: 6),
          Text(
            isNew ? 'Kỷ lục mới!' : 'Kỷ lục: ${widget.bestScore}',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: isNew ? const Color(0xFFE65100) : kInk,
            ),
          ),
        ],
      ),
    );
    if (!isNew) return badge;
    return ScaleTransition(
      scale: CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 0.9, curve: Curves.elasticOut),
      ),
      child: badge,
    );
  }

  Widget _buildStars() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(3, (i) {
        final anim = CurvedAnimation(
          parent: _controller,
          curve: Interval(i * 0.18, (i * 0.18 + 0.4).clamp(0, 1),
              curve: Curves.elasticOut),
        );
        final filled = i < widget.stars;
        final size = i == 1 ? 72.0 : 54.0;
        return Padding(
          padding: EdgeInsets.only(bottom: i == 1 ? 10 : 0),
          child: ScaleTransition(
            scale: anim,
            child: Icon(
              filled ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size,
              color: filled ? const Color(0xFFFFC107) : Colors.grey.shade400,
            ),
          ),
        );
      }),
    );
  }
}

class _LevelTag extends StatelessWidget {
  const _LevelTag({required this.level});

  final LevelRef level;

  @override
  Widget build(BuildContext context) {
    final island = level.islandData;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: island.color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        '${island.emoji} ${island.name} · Màn ${level.index + 1}',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: darken(island.color, 0.3),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 26),
          Text(
            value,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              color: kInk,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: Colors.blueGrey),
          ),
        ],
      ),
    );
  }
}
