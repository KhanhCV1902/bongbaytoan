import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/levels.dart';
import '../game/question.dart';

/// Số sao của một lượt chơi: hết tim = 0; không sai = 3; sai ≤ 2 = 2; còn lại 1.
int starsFor({required bool completed, required int mistakes}) {
  if (!completed) return 0;
  if (mistakes == 0) return 3;
  if (mistakes <= 2) return 2;
  return 1;
}

class SaveResult {
  const SaveResult({
    required this.previousBest,
    required this.isNewRecord,
    required this.isNewStars,
    this.newCrownIsland,
    this.newGrandCrown = false,
  });

  final int previousBest;
  final bool isNewRecord;
  final bool isNewStars;

  /// Đảo vừa được chinh phục nhờ lượt chơi này (nhận vương miện nhỏ).
  final int? newCrownIsland;

  /// Vừa chinh phục đủ 5 đảo → nhận vương miện lớn.
  final bool newGrandCrown;
}

/// Lưu kỷ lục, số sao (chơi tự chọn + Phiêu lưu) và cài đặt.
///
/// Nếu chưa gọi [load] (ví dụ trong test), dữ liệu chỉ nằm trong bộ nhớ.
class ProgressStore extends ChangeNotifier {
  ProgressStore();

  static ProgressStore instance = ProgressStore();

  static const _musicKey = 'settings.music';
  static const _sfxKey = 'settings.sfx';

  SharedPreferences? _prefs;
  final Map<String, int> _ints = {};
  bool _musicOn = true;
  bool _sfxOn = true;

  bool get musicOn => _musicOn;
  bool get sfxOn => _sfxOn;

  static int get maxPracticeStars =>
      Operation.values.length * Difficulty.values.length * 3;
  static int get maxAdventureStars => allLevels.length * 3;
  static int get maxTotalStars => maxPracticeStars + maxAdventureStars;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _prefs = prefs;
      for (final key in prefs.getKeys()) {
        if (key.startsWith('score.') || key.startsWith('stars.')) {
          final v = prefs.getInt(key);
          if (v != null) _ints[key] = v;
        }
      }
      _musicOn = prefs.getBool(_musicKey) ?? true;
      _sfxOn = prefs.getBool(_sfxKey) ?? true;
    } catch (e) {
      debugPrint('ProgressStore.load failed: $e');
    }
    notifyListeners();
  }

  // ───────────────────────── Kỷ lục & sao ─────────────────────────

  static String _practiceSlot(Operation op, Difficulty d) =>
      '${op.name}.${d.name}';

  int bestScore(Operation op, Difficulty d) =>
      _ints['score.${_practiceSlot(op, d)}'] ?? 0;

  int bestStars(Operation op, Difficulty d) =>
      _ints['stars.${_practiceSlot(op, d)}'] ?? 0;

  int levelStars(LevelRef level) => _ints['stars.${level.slot}'] ?? 0;

  int levelBestScore(LevelRef level) => _ints['score.${level.slot}'] ?? 0;

  int _sumStars(bool Function(String key) where) => _ints.entries
      .where((e) => e.key.startsWith('stars.') && where(e.key))
      .fold(0, (sum, e) => sum + e.value);

  int get adventureStars => _sumStars((k) => k.startsWith('stars.level.'));
  int get practiceStars => _sumStars((k) => !k.startsWith('stars.level.'));
  int get totalStars => _sumStars((_) => true);

  SaveResult saveResult({
    required GameConfig config,
    required int score,
    required int stars,
  }) {
    final scoreKey = 'score.${config.slot}';
    final starsKey = 'stars.${config.slot}';
    final prevScore = _ints[scoreKey] ?? 0;
    final prevStars = _ints[starsKey] ?? 0;
    final island = config.level?.island;
    final hadCrown = island != null && hasCrown(island);
    final hadGrand = hasGrandCrown;

    final newRecord = score > prevScore;
    final newStars = stars > prevStars;
    if (newRecord) _setInt(scoreKey, score);
    if (newStars) _setInt(starsKey, stars);
    if (newRecord || newStars) notifyListeners();

    return SaveResult(
      previousBest: prevScore,
      isNewRecord: newRecord,
      isNewStars: newStars,
      newCrownIsland:
          island != null && !hadCrown && hasCrown(island) ? island : null,
      newGrandCrown: !hadGrand && hasGrandCrown,
    );
  }

  // ───────────────────────── Bản đồ ─────────────────────────

  /// Màn mở khi là màn đầu tiên hoặc màn trước đã đạt ít nhất 1 sao.
  bool isUnlocked(LevelRef level) {
    final prev = level.previous;
    return prev == null || levelStars(prev) > 0;
  }

  /// Màn đầu tiên chưa qua; nếu đã qua hết thì là màn cuối cùng.
  LevelRef get currentLevel => allLevels.firstWhere(
        (l) => levelStars(l) == 0,
        orElse: () => allLevels.last,
      );

  // ───────────────────────── Vương miện ─────────────────────────

  /// Vương miện nhỏ của một đảo: có khi đã qua đủ mọi màn của đảo đó.
  bool hasCrown(int island) =>
      completedLevelsOnIsland(island) == islands[island].levels.length;

  List<bool> get crowns =>
      [for (var i = 0; i < islands.length; i++) hasCrown(i)];

  int get crownCount => crowns.where((c) => c).length;

  /// Vương miện lớn: chinh phục cả 5 đảo.
  bool get hasGrandCrown => crownCount == islands.length;

  int completedLevelsOnIsland(int island) =>
      allLevels.where((l) => l.island == island && levelStars(l) > 0).length;

  // ───────────────────────── Cài đặt ─────────────────────────

  set musicOn(bool v) {
    if (v == _musicOn) return;
    _musicOn = v;
    _prefs?.setBool(_musicKey, v);
    notifyListeners();
  }

  set sfxOn(bool v) {
    if (v == _sfxOn) return;
    _sfxOn = v;
    _prefs?.setBool(_sfxKey, v);
    notifyListeners();
  }

  void _setInt(String key, int v) {
    _ints[key] = v;
    _prefs?.setInt(key, v);
  }
}
