/// Toàn bộ chữ trong game, theo ngôn ngữ của máy. Mặc định là tiếng Anh;
/// `main()` đặt lại ngay khi mở app.
Strings strings = const EnglishStrings();

abstract class Strings {
  const Strings();

  /// [tag] là mã ngôn ngữ như "vi-VN". Ngoài tiếng Việt thì đều dùng tiếng Anh.
  factory Strings.of(String tag) =>
      tag.toLowerCase().split(RegExp('[-_]')).first == 'vi'
          ? const VietnameseStrings()
          : const EnglishStrings();

  // Tên game.
  String get appName;

  /// Tên game ngắt thành hai dòng cho trang chủ.
  String get titleLines;

  // Phép tính, độ khó, đảo.

  /// Theo thứ tự của `Operation.values`.
  List<String> get operations;

  /// Dấu chia: sách Việt Nam viết ":", sách tiếng Anh viết "÷".
  String get divideSign;

  /// Ví dụ "Phép cộng +".
  String operationWithSign(String name, String sign);
  String get mixedOperations;

  /// Theo thứ tự của `Difficulty.values`.
  List<String> get difficulties;
  List<String> get difficultyGrades;

  /// Đảo của lớp 1 đến lớp 5.
  List<String> get islands;
  String grade(int n);
  String level(int n);
  String bossLevel(int n);

  // Trang chủ.
  String get adventure;
  String get practice;
  String get playNow;
  String get mathKing;
  String get allIslandsDone;

  // Nút dùng chung.
  String get back;
  String get musicOff;
  String get musicOn;
  String get soundOff;
  String get soundOn;
  String get map;
  String get playAgain;

  // Màn chơi.
  List<String> get praises;
  String get tryAgain;
  String answerIs(int answer);
  String get outOfHearts;
  String question(int number, int total);
  String streak(int n);
  String get tapHint;
  String get paused;
  String get resume;
  String get quit;

  // Bản đồ.
  String get levelLocked;
  String get summitDone;
  String get summitGoal;
  String get islandLocked;
  String get islandDone;
  String levelsDone(int done, int total);
  String questions(int n);
  String get fastBalloons;
  String best(int score);
  String get bossHint;
  String get play;

  // Màn kết quả.

  /// Theo số sao: 0, 1, 2, 3.
  List<String> get resultTitles;
  List<String> get resultSubtitles;
  String get needOneStar;
  String get mapDone;
  String get bossBeaten;
  String get score;
  String get correct;
  String get bestStreak;
  String get nextLevel;
  String get grandCrown;
  String get grandCrownWhy;
  String islandCrown(String island);
  String get newRecord;
  String record(int score);
}

class EnglishStrings extends Strings {
  const EnglishStrings();

  @override
  String get appName => 'Balloon Math';
  @override
  String get titleLines => 'Balloon\nMath';

  @override
  final operations = const [
    'Addition',
    'Subtraction',
    'Multiplication',
    'Division',
    'Mixed',
  ];
  @override
  String get divideSign => '÷';
  @override
  String operationWithSign(String name, String sign) => '$name $sign';
  @override
  String get mixedOperations => 'Mixed operations';
  @override
  final difficulties = const ['Easy', 'Medium', 'Hard'];
  @override
  final difficultyGrades = const ['Grade 1', 'Grades 2–3', 'Grades 4–5'];
  @override
  final islands = const [
    'Candy Island',
    'Jungle Island',
    'Coral Island',
    'Volcano Island',
    'Cloud Island',
  ];
  @override
  String grade(int n) => 'Grade $n';
  @override
  String level(int n) => 'Level $n';
  @override
  String bossLevel(int n) => 'Level $n · Boss';

  @override
  String get adventure => 'Adventure';
  @override
  String get practice => 'Practice';
  @override
  String get playNow => 'PLAY NOW';
  @override
  String get mathKing => 'Math Champion!';
  @override
  String get allIslandsDone => 'All 5 islands conquered';

  @override
  String get back => 'Back';
  @override
  String get musicOff => 'Turn music off';
  @override
  String get musicOn => 'Turn music on';
  @override
  String get soundOff => 'Turn sound off';
  @override
  String get soundOn => 'Turn sound on';
  @override
  String get map => 'Map';
  @override
  String get playAgain => 'Play again';

  @override
  final praises = const [
    'Great job!',
    'Awesome!',
    'Correct!',
    'Excellent!',
    'Super!',
  ];
  @override
  String get tryAgain => 'Not quite, try again!';
  @override
  String answerIs(int answer) => 'The answer is $answer';
  @override
  String get outOfHearts => 'Out of hearts!';
  @override
  String question(int number, int total) => 'Question $number/$total';
  @override
  String streak(int n) => '🔥 $n in a row!';
  @override
  String get tapHint => 'Tap the balloon with the answer!';
  @override
  String get paused => 'Paused';
  @override
  String get resume => 'Resume';
  @override
  String get quit => 'Quit';

  @override
  String get levelLocked => 'Finish the level before this one first!';
  @override
  String get summitDone => 'Math Champion! You conquered all 5 islands';
  @override
  String get summitGoal => 'Conquer all 5 islands to win the Grand Crown!';
  @override
  String get islandLocked => 'Finish the last island to unlock';
  @override
  String get islandDone => 'Conquered!';
  @override
  String levelsDone(int done, int total) => '$done/$total levels';
  @override
  String questions(int n) => '$n questions';
  @override
  String get fastBalloons => 'Fast balloons';
  @override
  String best(int score) => 'Best $score';
  @override
  String get bossHint => 'Win to earn the island crown!';
  @override
  String get play => 'PLAY';

  @override
  final resultTitles = const [
    'Keep going!',
    'You did it!',
    'Well done!',
    'Excellent!',
  ];
  @override
  final resultSubtitles = const [
    'No hearts left. Let’s play again!',
    'Practice a little more to get 3 stars!',
    'So close to perfect!',
    'Not a single mistake. You’re a math star!',
  ];
  @override
  String get needOneStar =>
      'You need at least 1 ⭐ to unlock the next level. Try again!';
  @override
  String get mapDone => 'You conquered the whole map! 🎉';
  @override
  String get bossBeaten => 'Boss level beaten! On to the next island!';
  @override
  String get score => 'Score';
  @override
  String get correct => 'Correct';
  @override
  String get bestStreak => 'Best streak';
  @override
  String get nextLevel => 'Next level';
  @override
  String get grandCrown => 'GRAND CROWN!';
  @override
  String get grandCrownWhy => 'All 5 islands conquered. Math Champion!';
  @override
  String islandCrown(String island) => 'You won the $island crown!';
  @override
  String get newRecord => 'New best score!';
  @override
  String record(int score) => 'Best score: $score';
}

class VietnameseStrings extends Strings {
  const VietnameseStrings();

  @override
  String get appName => 'Bóng Bay Toán';
  @override
  String get titleLines => 'Bóng Bay\nToán';

  @override
  final operations = const ['Cộng', 'Trừ', 'Nhân', 'Chia', 'Trộn'];
  @override
  String get divideSign => ':';
  @override
  String operationWithSign(String name, String sign) =>
      'Phép ${name.toLowerCase()} $sign';
  @override
  String get mixedOperations => 'Trộn phép tính';
  @override
  final difficulties = const ['Dễ', 'Vừa', 'Khó'];
  @override
  final difficultyGrades = const ['Lớp 1', 'Lớp 2–3', 'Lớp 4–5'];
  @override
  final islands = const [
    'Đảo Kẹo Ngọt',
    'Đảo Rừng Xanh',
    'Đảo San Hô',
    'Đảo Núi Lửa',
    'Đảo Mây Trời',
  ];
  @override
  String grade(int n) => 'Lớp $n';
  @override
  String level(int n) => 'Màn $n';
  @override
  String bossLevel(int n) => 'Màn $n · Màn trùm';

  @override
  String get adventure => 'Phiêu lưu';
  @override
  String get practice => 'Luyện tập';
  @override
  String get playNow => 'CHƠI NGAY';
  @override
  String get mathKing => 'Vua Toán Học!';
  @override
  String get allIslandsDone => 'Đã chinh phục cả 5 hòn đảo';

  @override
  String get back => 'Quay lại';
  @override
  String get musicOff => 'Tắt nhạc';
  @override
  String get musicOn => 'Bật nhạc';
  @override
  String get soundOff => 'Tắt âm thanh';
  @override
  String get soundOn => 'Bật âm thanh';
  @override
  String get map => 'Bản đồ';
  @override
  String get playAgain => 'Chơi lại';

  @override
  final praises = const [
    'Giỏi quá!',
    'Tuyệt vời!',
    'Chính xác!',
    'Xuất sắc!',
    'Siêu quá!',
  ];
  @override
  String get tryAgain => 'Chưa đúng rồi, thử lại nhé!';
  @override
  String answerIs(int answer) => 'Đáp án đúng là $answer';
  @override
  String get outOfHearts => 'Hết tim rồi!';
  @override
  String question(int number, int total) => 'Câu $number/$total';
  @override
  String streak(int n) => '🔥 Chuỗi đúng x$n!';
  @override
  String get tapHint => 'Chạm vào bóng có đáp án đúng!';
  @override
  String get paused => 'Tạm dừng';
  @override
  String get resume => 'Chơi tiếp';
  @override
  String get quit => 'Thoát';

  @override
  String get levelLocked => 'Hãy qua màn trước để mở màn này nhé!';
  @override
  String get summitDone => 'Vua Toán Học! Bé đã chinh phục cả 5 đảo';
  @override
  String get summitGoal => 'Chinh phục cả 5 đảo để nhận Vương miện lớn!';
  @override
  String get islandLocked => 'Qua đảo trước để mở';
  @override
  String get islandDone => 'Đã chinh phục!';
  @override
  String levelsDone(int done, int total) => '$done/$total màn';
  @override
  String questions(int n) => '$n câu';
  @override
  String get fastBalloons => 'Bóng bay nhanh';
  @override
  String best(int score) => 'Kỷ lục $score';
  @override
  String get bossHint => 'Thắng để nhận vương miện đảo!';
  @override
  String get play => 'CHƠI';

  @override
  final resultTitles = const [
    'Cố lên nhé!',
    'Hoàn thành rồi!',
    'Giỏi lắm!',
    'Xuất sắc!',
  ];
  @override
  final resultSubtitles = const [
    'Hết tim mất rồi. Mình chơi lại nhé!',
    'Luyện thêm chút nữa để được 3 sao nha!',
    'Gần như hoàn hảo rồi đó!',
    'Không sai câu nào. Bé là siêu sao toán học!',
  ];
  @override
  String get needOneStar => 'Cần ít nhất 1 ⭐ để mở màn tiếp theo. Thử lại nhé!';
  @override
  String get mapDone => 'Bé đã chinh phục toàn bộ bản đồ! 🎉';
  @override
  String get bossBeaten => 'Hạ màn trùm rồi! Sang đảo mới thôi!';
  @override
  String get score => 'Điểm';
  @override
  String get correct => 'Câu đúng';
  @override
  String get bestStreak => 'Chuỗi đúng';
  @override
  String get nextLevel => 'Màn tiếp theo';
  @override
  String get grandCrown => 'VƯƠNG MIỆN LỚN!';
  @override
  String get grandCrownWhy => 'Chinh phục cả 5 đảo — Vua Toán Học!';
  @override
  String islandCrown(String island) => 'Nhận vương miện $island!';
  @override
  String get newRecord => 'Kỷ lục mới!';
  @override
  String record(int score) => 'Kỷ lục: $score';
}
