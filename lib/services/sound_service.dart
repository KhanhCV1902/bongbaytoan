import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'progress_store.dart';

enum Sfx { pop, correct, combo, wrong, miss, win, lose, click }

/// Phát hiệu ứng âm thanh và nhạc nền (lặp vô hạn).
///
/// Mọi lỗi phát âm thanh đều bị bỏ qua để game không bao giờ bị crash vì
/// âm thanh. Nếu chưa gọi [init] (ví dụ trong test), mọi lệnh phát là no-op.
class SoundService with WidgetsBindingObserver {
  /// [deferUntilGesture]: chờ lần chạm đầu tiên rồi mới tạo trình phát.
  /// Mặc định bật trên web — xem giải thích ở [init].
  @visibleForTesting
  SoundService({bool? deferUntilGesture, Future<void> Function()? loader})
      : _deferUntilGesture = deferUntilGesture ?? kIsWeb,
        _loaderOverride = loader;

  static final SoundService instance = SoundService();

  static const _musicVolume = 0.3;

  final bool _deferUntilGesture;
  final Future<void> Function()? _loaderOverride;

  final Map<Sfx, AudioPool> _pools = {};
  AudioPlayer? _music;
  bool _started = false;
  bool _waitingForGesture = false;
  bool _ready = false;
  bool _appActive = true;

  ProgressStore get _store => ProgressStore.instance;

  /// Đã nạp xong âm thanh và sẵn sàng phát.
  bool get isReady => _ready;

  /// Trên web, audioplayers cho mỗi trình phát đi qua một AudioContext riêng.
  /// Chrome "đóng băng" (suspended) mọi AudioContext tạo ra TRƯỚC lần chạm
  /// đầu tiên của người dùng → trình phát tạo sẵn lúc mở app sẽ im lặng và
  /// kẹt luôn (đây là lý do quả bóng đúng đầu tiên không có tiếng nổ).
  /// Vì vậy trên web ta đợi lần chạm đầu tiên rồi mới tạo trình phát; trên
  /// Android/iOS thì nạp sẵn ngay để lần phát đầu không bị trễ.
  Future<void> init() async {
    if (_started || _waitingForGesture) return;
    if (_deferUntilGesture) {
      _waitingForGesture = true;
      GestureBinding.instance.pointerRouter.addGlobalRoute(_onFirstPointer);
      return;
    }
    await _load();
  }

  void _onFirstPointer(PointerEvent event) {
    if (event is! PointerDownEvent && event is! PointerUpEvent) return;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onFirstPointer);
    _waitingForGesture = false;
    unawaited(_load());
  }

  Future<void> _load() async {
    if (_started) return;
    _started = true;
    try {
      final loader = _loaderOverride;
      if (loader != null) {
        await loader();
      } else {
        await _createPlayers();
      }
      _ready = true;
      WidgetsBinding.instance.addObserver(this);
      _store.addListener(_syncMusic);
      _syncMusic();
    } catch (e) {
      debugPrint('SoundService init failed: $e');
    }
  }

  Future<void> _createPlayers() async {
    // Hiệu ứng và nhạc phát chồng lên nhau, không giành audio focus của nhau.
    await AudioPlayer.global.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
    // Nạp song song cho nhanh — trên web việc này diễn ra ngay sau lần chạm
    // đầu tiên, nên phải xong trước khi quả bóng đầu tiên bay lên.
    final pools = await Future.wait([
      for (final s in Sfx.values)
        AudioPool.createFromAsset(
          path: 'sounds/${s.name}.wav',
          maxPlayers: s == Sfx.pop || s == Sfx.click ? 4 : 2,
        ),
    ]);
    for (var i = 0; i < Sfx.values.length; i++) {
      _pools[Sfx.values[i]] = pools[i];
    }
    final music = AudioPlayer(playerId: 'music');
    await music.setReleaseMode(ReleaseMode.loop);
    await music.setVolume(_musicVolume);
    await music.setSource(AssetSource('sounds/music.wav'));
    _music = music;
  }

  void play(Sfx sfx, {double volume = 1.0}) {
    if (!_ready) return;
    _syncMusic();
    if (!_store.sfxOn) return;
    final pool = _pools[sfx];
    if (pool == null) return;
    unawaited(pool.start(volume: volume).then((_) {}, onError: (Object e) {
      debugPrint('play $sfx failed: $e');
    }));
  }

  void _syncMusic() {
    final music = _music;
    if (music == null) return;
    final shouldPlay = _store.musicOn && _appActive;
    final playing = music.state == PlayerState.playing;
    Future<void>? op;
    if (shouldPlay && !playing) {
      op = music.resume();
    } else if (!shouldPlay && playing) {
      op = music.pause();
    }
    op?.catchError((Object e) => debugPrint('music failed: $e'));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    _syncMusic();
  }
}
