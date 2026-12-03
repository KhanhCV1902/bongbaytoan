import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../game/balloon_model.dart';
import '../game/levels.dart';
import '../game/question.dart';
import '../services/progress_store.dart';
import '../services/sound_service.dart';
import '../widgets/balloon_shape.dart';
import '../widgets/big_button.dart';
import '../widgets/color_utils.dart';
import '../widgets/effects.dart';
import '../widgets/sky_background.dart';
import '../widgets/sound_toggles.dart';
import 'result_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.config});

  final GameConfig config;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const maxHearts = 5;

  GameConfig get _config => widget.config;
  int get totalQuestions => _config.questionCount;
  static const _praises = [
    'Giỏi quá!',
    'Tuyệt vời!',
    'Chính xác!',
    'Xuất sắc!',
    'Siêu quá!',
  ];
  static const _good = Color(0xFF2E7D32);
  static const _warn = Color(0xFFEF6C00);
  static const _bad = Color(0xFFC62828);

  final _rng = Random();
  late final QuestionGenerator _generator = QuestionGenerator(_rng);
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  double _time = 0;

  /// Kích thước vùng bóng bay (giữa thanh trên và thẻ câu hỏi).
  Size _area = Size.zero;
  final List<BalloonModel> _balloons = [];
  final List<Particle> _particles = [];
  final List<FloatingLabel> _labels = [];
  int _nextId = 0;

  Question? _question;
  int _questionNumber = 0;
  int _answered = 0;
  int _hearts = maxHearts;
  int _score = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _correct = 0;
  int _mistakes = 0;

  bool _paused = false;
  bool _waiting = false;
  double _waitTimer = 0;
  bool _gameOver = false;
  bool _finished = false;

  /// null: chưa trả lời; true: đã trả lời đúng; false: bỏ lỡ.
  bool? _revealed;
  String? _feedback;
  Color _feedbackColor = _good;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !_paused && !_finished) {
      setState(() => _paused = true);
    }
  }

  double get _balloonWidth {
    final laneW = _area.width / _config.difficulty.balloonCount;
    return min(laneW * 0.84, 118);
  }

  double get _bodyHeight => _balloonWidth * BalloonShape.bodyRatio;

  // ───────────────────────── Vòng lặp game ─────────────────────────

  void _onTick(Duration elapsed) {
    var dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (dt > 0.05) dt = 0.05;
    if (_paused || _finished || _area.isEmpty) return;
    _time += dt;
    _update(dt);
    setState(() {});
  }

  void _update(double dt) {
    if (_question == null && !_waiting) {
      _startQuestion();
      return;
    }

    final bodyH = _bodyHeight;
    for (final b in _balloons) {
      b.phase += dt * 1.8;
      if (b.wrongTimer > 0) b.wrongTimer -= dt;
      switch (b.state) {
        case BalloonState.flying:
        case BalloonState.wrong:
          b.y -= b.speed * dt;
        case BalloonState.leaving:
          b.y -= b.speed * 2.5 * dt;
          b.opacity = max(0, b.opacity - dt * 1.8);
        case BalloonState.popped:
          break;
      }
    }

    if (!_waiting) {
      final missed = _balloons.any((b) =>
          b.isCorrect && b.state == BalloonState.flying && b.y + bodyH < 0);
      if (missed) _onMissed();
    }

    _balloons.removeWhere((b) =>
        b.state == BalloonState.popped ||
        b.opacity <= 0 ||
        b.y + bodyH * BalloonShape.totalRatio < 0);

    updateParticles(_particles, dt);
    for (final l in _labels) {
      l.position = l.position.translate(0, -50 * dt);
      l.life -= dt;
    }
    _labels.removeWhere((l) => l.life <= 0);

    if (_waiting) {
      _waitTimer -= dt;
      if (_waitTimer <= 0) {
        if (_gameOver) {
          _finish();
        } else {
          _startQuestion();
        }
      }
    }
  }

  void _startQuestion() {
    if (_questionNumber >= totalQuestions) {
      _finish();
      return;
    }
    final d = _config.difficulty;
    final q = _generator.next(_config.operation, d);
    final opts = _generator.options(q.answer, d.balloonCount);
    final lanes = List.generate(opts.length, (i) => i)..shuffle(_rng);
    final colors = List.of(balloonPalette)..shuffle(_rng);
    final laneW = _area.width / opts.length;
    // Bóng bay nhanh dần theo tiến độ màn chơi.
    final baseSpeed = _area.height /
        d.riseSeconds *
        _config.speedFactor *
        (1 + _questionNumber * 0.025);

    _balloons.removeWhere((b) => b.state != BalloonState.leaving);
    for (var i = 0; i < opts.length; i++) {
      _balloons.add(BalloonModel(
        id: _nextId++,
        value: opts[i],
        isCorrect: opts[i] == q.answer,
        color: colors[i % colors.length],
        baseX: laneW * (lanes[i] + 0.5),
        y: _area.height + 10 + _rng.nextDouble() * _area.height * 0.22,
        speed: baseSpeed * (0.85 + _rng.nextDouble() * 0.3),
        phase: _rng.nextDouble() * pi * 2,
        swayAmp: laneW * (0.03 + _rng.nextDouble() * 0.04),
      ));
    }

    _question = q;
    _questionNumber++;
    _waiting = false;
    _revealed = null;
    _feedback = null;
  }

  // ───────────────────────── Xử lý chạm ─────────────────────────

  void _onBalloonTap(BalloonModel b) {
    if (_paused || _waiting || b.state != BalloonState.flying) return;
    setState(() {
      if (b.isCorrect) {
        _onCorrect(b);
      } else {
        _onWrong(b);
      }
    });
  }

  void _onCorrect(BalloonModel b) {
    final center = Offset(b.x, b.y + _bodyHeight / 2);
    b.state = BalloonState.popped;
    _particles.addAll(createBurst(center, b.color, _rng));

    _combo++;
    _bestCombo = max(_bestCombo, _combo);
    _correct++;
    final gained = 10 + min(_combo - 1, 5) * 2;
    _score += gained;
    _labels.add(FloatingLabel(text: '+$gained', position: center));

    _sendOthersAway(except: b);
    _answered++;
    _revealed = true;
    _feedback = _praises[_rng.nextInt(_praises.length)];
    _feedbackColor = _good;
    _waiting = true;
    _waitTimer = 0.9;
    HapticFeedback.mediumImpact();
    final sound = SoundService.instance;
    sound.play(Sfx.pop);
    sound.play(_combo % 3 == 0 ? Sfx.combo : Sfx.correct, volume: 0.8);
  }

  void _onWrong(BalloonModel b) {
    b.state = BalloonState.wrong;
    b.wrongTimer = 0.45;
    _combo = 0;
    _mistakes++;
    _feedback = 'Chưa đúng rồi, thử lại nhé!';
    _feedbackColor = _warn;
    HapticFeedback.heavyImpact();
    SoundService.instance.play(Sfx.wrong);
    _loseHeart();
  }

  void _onMissed() {
    _combo = 0;
    _mistakes++;
    _answered++;
    _revealed = false;
    _feedback = 'Đáp án đúng là ${_question!.answer}';
    _feedbackColor = _bad;
    _sendOthersAway();
    _waiting = true;
    _waitTimer = 1.6;
    SoundService.instance.play(Sfx.miss);
    _loseHeart();
  }

  void _loseHeart() {
    _hearts = max(0, _hearts - 1);
    if (_hearts == 0) {
      _gameOver = true;
      _sendOthersAway();
      _feedback = 'Hết tim rồi!';
      _feedbackColor = _bad;
      _waiting = true;
      _waitTimer = 1.4;
    }
  }

  void _sendOthersAway({BalloonModel? except}) {
    for (final o in _balloons) {
      if (o != except && o.state != BalloonState.popped) {
        o.state = BalloonState.leaving;
      }
    }
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    _ticker.stop();
    final stars = starsFor(completed: !_gameOver, mistakes: _mistakes);
    final saved = ProgressStore.instance.saveResult(
      config: _config,
      score: _score,
      stars: stars,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => ResultScreen(
          config: _config,
          score: _score,
          correct: _correct,
          total: totalQuestions,
          bestCombo: _bestCombo,
          stars: stars,
          bestScore: max(_score, saved.previousBest),
          isNewRecord: saved.isNewRecord,
          newCrownIsland: saved.newCrownIsland,
          newGrandCrown: saved.newGrandCrown,
        ),
      ));
    });
  }

  void _restart() {
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => GameScreen(config: _config),
    ));
  }

  // ───────────────────────── Giao diện ─────────────────────────

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _paused,
      onPopInvoked: (didPop) {
        if (!didPop) setState(() => _paused = true);
      },
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: SkyPainter(_time)),
            ),
            SafeArea(
              child: Column(
                children: [
                  _buildTopBar(),
                  _buildProgress(),
                  Expanded(
                    child: LayoutBuilder(builder: (context, constraints) {
                      _area = constraints.biggest;
                      return _buildPlayArea();
                    }),
                  ),
                  _buildQuestionCard(),
                ],
              ),
            ),
            if (_paused) _buildPauseOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayArea() {
    final w = _balloonWidth;
    return ClipRect(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final b in _balloons)
            Positioned(
              key: ValueKey(b.id),
              left: b.x - w / 2,
              top: b.y,
              width: w,
              height: w * BalloonShape.totalRatio,
              child: GameBalloon(
                model: b,
                width: w,
                onTap: () => _onBalloonTap(b),
              ),
            ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: ParticlePainter(_particles)),
            ),
          ),
          for (final l in _labels)
            Positioned(
              left: l.position.dx - 50,
              top: l.position.dy - 24,
              width: 100,
              child: IgnorePointer(
                child: Opacity(
                  opacity: l.life.clamp(0.0, 1.0),
                  child: Text(
                    l.text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFEB3B),
                      shadows: [
                        Shadow(
                            color: Color(0xFFE65100),
                            blurRadius: 0,
                            offset: Offset(2, 2)),
                        Shadow(color: Colors.black26, blurRadius: 6),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          _CircleButton(
            icon: Icons.pause_rounded,
            onTap: () => setState(() => _paused = true),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              children: [
                for (var i = 0; i < maxHearts; i++)
                  AnimatedScale(
                    scale: i < _hearts ? 1 : 0.8,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutBack,
                    child: Icon(
                      i < _hearts
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: const Color(0xFFE53935),
                      size: 28,
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                    color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_rounded,
                    color: Color(0xFFFFB300), size: 26),
                const SizedBox(width: 4),
                Text(
                  '$_score',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: kInk,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgress() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Row(
        children: [
          Text(
            'Câu ${max(1, _questionNumber)}/$totalQuestions',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: kInk,
              fontSize: 15,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: _answered / totalQuestions),
                duration: const Duration(milliseconds: 400),
                builder: (context, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 12,
                  backgroundColor: Colors.white70,
                  valueColor: AlwaysStoppedAnimation(_config.operation.color),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard() {
    final q = _question;
    final answerText = switch (_revealed) {
      null => '?',
      _ => '${q?.answer ?? ''}',
    };
    final answerColor = switch (_revealed) {
      null => const Color(0xFFFF7043),
      true => _good,
      false => _bad,
    };

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _config.operation.color, width: 4),
        boxShadow: const [
          BoxShadow(
              color: Colors.black26, blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 64,
            child: q == null
                ? const SizedBox.shrink()
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontSize: 52,
                          fontWeight: FontWeight.w900,
                          color: kInk,
                        ),
                        children: [
                          TextSpan(text: '${q.prompt} = '),
                          TextSpan(
                            text: answerText,
                            style: TextStyle(color: answerColor),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
          SizedBox(
            height: 28,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Text(
                _feedback ??
                    (_combo >= 2
                        ? '🔥 Chuỗi đúng x$_combo!'
                        : 'Chạm vào bóng có đáp án đúng!'),
                key: ValueKey('${_feedback ?? ''}$_combo'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _feedback != null
                      ? _feedbackColor
                      : (_combo >= 2 ? _warn : Colors.blueGrey),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPauseOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black54,
        alignment: Alignment.center,
        child: Container(
          margin: const EdgeInsets.all(32),
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Tạm dừng',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: kInk,
                ),
              ),
              const SizedBox(height: 12),
              const SoundToggles(),
              const SizedBox(height: 16),
              BigButton(
                label: 'Chơi tiếp',
                icon: Icons.play_arrow_rounded,
                color: const Color(0xFF43A047),
                onPressed: () => setState(() => _paused = false),
              ),
              const SizedBox(height: 10),
              BigButton(
                label: 'Chơi lại',
                icon: Icons.refresh_rounded,
                color: const Color(0xFF1E88E5),
                fontSize: 20,
                onPressed: _restart,
              ),
              const SizedBox(height: 10),
              BigButton(
                label: 'Thoát',
                icon: Icons.home_rounded,
                color: const Color(0xFFFB8C00),
                fontSize: 20,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 3,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: kInk, size: 28),
        ),
      ),
    );
  }
}
