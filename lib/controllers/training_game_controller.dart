import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/game_result.dart';
import '../models/joker_type.dart';
import '../services/dictionary_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../services/turkish_utils.dart';

/// Core engine for Phase 1 Training Mode (Free Endless Chain & Word of the Day).
class TrainingGameController extends ChangeNotifier {
  TrainingGameController({
    required this.dictionary,
    required this.storage,
    required this.sound,
    required this.variant,
    DateTime? now,
    String? customStarterWord,
  }) : _startDate = now ?? DateTime.now() {
    final starter = customStarterWord != null
        ? TurkishUtils.toUpperTr(customStarterWord)
        : (variant == TrainingModeVariant.daily
            ? dictionary.pickDailyStarter(_startDate)
            : dictionary.pickRandomStarter());
    _chain.add(starter);
    _usedWords.add(starter);
    _previousBest = variant == TrainingModeVariant.daily
        ? storage.dailyBestFor(_startDate)
        : storage.bestFreeChain;
  }

  final DictionaryService dictionary;
  final StorageService storage;
  final SoundService sound;
  final TrainingModeVariant variant;
  final DateTime _startDate;

  static const double initialSeconds = 15.0;
  static const double maxNormalSeconds = 20.0;
  static const double maxBoostedSeconds = 25.0;

  final List<String> _chain = [];
  final Set<String> _usedWords = {};
  final Set<JokerType> _usedJokersInMatch = {};

  double _remainingSeconds = initialSeconds;
  int _elapsedTenths = 0;
  int _previousBest = 0;
  int? _lastCountdownTickSecond;

  int? _selectedIndex;
  int? _hintedIndex;

  // Double-letter joker active state
  bool _doubleLetterMode = false;
  int? _firstChangedIndex;
  String? _firstChangedLetter;

  // UI feedback triggers
  int _errorShakeTick = 0;
  int _successPopTick = 0;
  int _bonusTick = 0;
  double _lastBonusSeconds = 0;
  String? _feedbackText;
  bool _feedbackIsError = false;

  bool _isGameOver = false;
  TrainingGameResult? _result;

  Timer? _timer;
  Timer? _feedbackTimer;

  // Getters
  List<String> get chain => List.unmodifiable(_chain);
  String get currentWord => _chain.last;
  int get wordsProduced => _chain.length - 1;
  int get previousBest => _previousBest;
  double get remainingSeconds => _remainingSeconds;
  double get timerProgress =>
      (_remainingSeconds / maxNormalSeconds).clamp(0.0, 1.0);

  int? get selectedIndex => _selectedIndex;
  int? get hintedIndex => _hintedIndex;

  bool get isDoubleLetterMode => _doubleLetterMode;
  int? get firstChangedIndex => _firstChangedIndex;
  String? get firstChangedLetter => _firstChangedLetter;

  int get errorShakeTick => _errorShakeTick;
  int get successPopTick => _successPopTick;
  int get bonusTick => _bonusTick;
  double get lastBonusSeconds => _lastBonusSeconds;
  String? get feedbackText => _feedbackText;
  bool get feedbackIsError => _feedbackIsError;

  bool get isGameOver => _isGameOver;
  TrainingGameResult? get result => _result;

  /// Letters currently displayed on the 4 wooden tiles (including any 1st-letter
  /// preview while Double-Letter joker mode is active).
  List<String> get displayLetters {
    final letters = TurkishUtils.lettersOf(currentWord);
    if (_doubleLetterMode &&
        _firstChangedIndex != null &&
        _firstChangedLetter != null) {
      letters[_firstChangedIndex!] = _firstChangedLetter!;
    }
    return letters;
  }

  /// Starts the countdown timer.
  void startTimer() {
    if (_isGameOver || _timer != null) return;
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      tick(0.1);
    });
  }

  /// Advances the clock by [deltaSeconds] (exposed for deterministic unit tests).
  void tick(double deltaSeconds) {
    if (_isGameOver) return;
    _remainingSeconds -= deltaSeconds;
    _elapsedTenths += (deltaSeconds * 10).round();
    if (_remainingSeconds <= 0) {
      _remainingSeconds = 0;
      _finishGame();
      return;
    }

    final ceilSec = _remainingSeconds.ceil();
    if (ceilSec <= 3 && ceilSec >= 1) {
      if (_lastCountdownTickSecond != ceilSec) {
        _lastCountdownTickSecond = ceilSec;
        sound.playTimerTick(urgent: ceilSec == 1);
      }
    } else if (ceilSec > 3) {
      _lastCountdownTickSecond = null;
    }
    notifyListeners();
  }

  bool isJokerUsedInMatch(JokerType type) => _usedJokersInMatch.contains(type);

  bool canUseJoker(JokerType type) {
    if (_isGameOver || !type.soloCompatible) return false;
    if (type == JokerType.doubleLetter && _doubleLetterMode) return true;
    if (_usedJokersInMatch.contains(type)) return false;
    return storage.jokerCount(type) > 0;
  }

  /// Selects a wooden letter tile (0..3) to replace.
  void selectTile(int index) {
    if (_isGameOver || index < 0 || index > 3) return;
    if (_doubleLetterMode && _firstChangedIndex == index) {
      // Allow tapping the already-changed 1st tile to re-edit it
      _selectedIndex = index;
      sound.playTileTap();
      notifyListeners();
      return;
    }
    _selectedIndex = index;
    sound.playTileTap();
    notifyListeners();
  }

  /// Handles a letter press on the Turkish QWERTY keyboard.
  Future<void> inputLetter(String rawLetter) async {
    if (_isGameOver) return;
    final letter = TurkishUtils.toUpperTr(rawLetter);

    if (_selectedIndex == null) {
      _showFeedback('Önce değiştirmek istediğin harfe dokun!', isError: false);
      return;
    }

    final idx = _selectedIndex!;
    final baseLetters = TurkishUtils.lettersOf(currentWord);

    if (_doubleLetterMode) {
      await _handleDoubleLetterInput(idx, letter, baseLetters);
      return;
    }

    // Single-letter mode
    if (baseLetters[idx] == letter) {
      // Same letter tapped; ignore without error penalty
      return;
    }

    final candidate = TurkishUtils.replaceAt(currentWord, idx, letter);
    await _validateAndCommit(candidate, consumeDoubleLetter: false);
  }

  Future<void> _handleDoubleLetterInput(
    int idx,
    String letter,
    List<String> baseLetters,
  ) async {
    // First letter step (or re-editing the first chosen tile)
    if (_firstChangedIndex == null || _firstChangedIndex == idx) {
      if (baseLetters[idx] == letter) {
        // Reverting back to original letter clears the 1st selection
        _firstChangedIndex = null;
        _firstChangedLetter = null;
        notifyListeners();
        return;
      }
      _firstChangedIndex = idx;
      _firstChangedLetter = letter;
      // Auto-advance selection to another tile or let user pick 2nd tile
      _selectedIndex = null;
      sound.playTileTap();
      _showFeedback('Şimdi 2. harfi seç ve değiştir!', isError: false);
      notifyListeners();
      return;
    }

    // Second different tile chosen -> build candidate & auto-validate!
    if (baseLetters[idx] == letter) {
      return;
    }

    final working = List<String>.from(baseLetters);
    working[_firstChangedIndex!] = _firstChangedLetter!;
    working[idx] = letter;
    final candidate = working.join();

    await _validateAndCommit(candidate, consumeDoubleLetter: true);
  }

  Future<void> _validateAndCommit(
    String candidate, {
    required bool consumeDoubleLetter,
  }) async {
    if (_usedWords.contains(candidate)) {
      _triggerError('"$candidate" bu oyunda kullanıldı!');
      return;
    }

    if (!dictionary.isValidWord(candidate)) {
      _triggerError('"$candidate" TDK sözlüğünde yok!');
      return;
    }

    // Valid move!
    _chain.add(candidate);
    _usedWords.add(candidate);
    _selectedIndex = null;
    _hintedIndex = null;

    if (consumeDoubleLetter) {
      _doubleLetterMode = false;
      _firstChangedIndex = null;
      _firstChangedLetter = null;
      _usedJokersInMatch.add(JokerType.doubleLetter);
      await storage.consumeJoker(JokerType.doubleLetter);
    }

    final bonus = _bonusForWordCount(wordsProduced);
    _remainingSeconds =
        (_remainingSeconds + bonus).clamp(0.0, maxNormalSeconds);
    if (_remainingSeconds.ceil() > 3) {
      _lastCountdownTickSecond = null;
    }
    _lastBonusSeconds = bonus;
    _bonusTick++;
    _successPopTick++;
    _clearFeedback();

    sound.playWordAccepted();
    notifyListeners();
  }

  /// Dynamic time bonus: +4s (1-14 words), +3s (15-29), +2s (30+).
  double _bonusForWordCount(int count) {
    if (count < 15) return 4.0;
    if (count < 30) return 3.0;
    return 2.0;
  }

  /// Activates one of the 3 solo-compatible jokers.
  Future<void> activateJoker(JokerType type) async {
    if (_isGameOver || !type.soloCompatible) return;

    // Toggle off double-letter mode if tapped again before committing
    if (type == JokerType.doubleLetter && _doubleLetterMode) {
      _doubleLetterMode = false;
      _firstChangedIndex = null;
      _firstChangedLetter = null;
      _selectedIndex = null;
      _showFeedback('Çift Harf iptal edildi', isError: false);
      notifyListeners();
      return;
    }

    if (_usedJokersInMatch.contains(type)) {
      _showFeedback('Her joker maçta en fazla 1 kez kullanılır', isError: false);
      return;
    }

    if (storage.jokerCount(type) <= 0) {
      _showFeedback('Bu jokerden kalmadı — Çantandan kazanabilirsin!',
          isError: true);
      return;
    }

    switch (type) {
      case JokerType.extraTime:
        await storage.consumeJoker(JokerType.extraTime);
        _usedJokersInMatch.add(JokerType.extraTime);
        _remainingSeconds =
            (_remainingSeconds + 5.0).clamp(0.0, maxBoostedSeconds);
        if (_remainingSeconds.ceil() > 3) {
          _lastCountdownTickSecond = null;
        }
        _lastBonusSeconds = 5.0;
        _bonusTick++;
        sound.playJoker();
        _showFeedback('+5 saniye eklendi!', isError: false);
        notifyListeners();
        break;

      case JokerType.hint:
        final pos = dictionary.findHintPosition(currentWord, _usedWords);
        if (pos == null) {
          _showFeedback(
            'Tek harfli çıkış yok — Çift Harf deneyebilirsin!',
            isError: false,
          );
          return;
        }
        await storage.consumeJoker(JokerType.hint);
        _usedJokersInMatch.add(JokerType.hint);
        _hintedIndex = pos;
        _selectedIndex = pos;
        sound.playJoker();
        _showFeedback('${pos + 1}. harfi değiştirebilirsin!', isError: false);
        notifyListeners();
        break;

      case JokerType.doubleLetter:
        _doubleLetterMode = true;
        _firstChangedIndex = null;
        _firstChangedLetter = null;
        sound.playJoker();
        _showFeedback('Çift Harf aktif: 2 harfi sırayla değiştir!',
            isError: false);
        notifyListeners();
        break;

      case JokerType.pass:
      case JokerType.pressure:
        break;
    }
  }

  /// Clears current selection or cancels pending double-letter change.
  void clearSelection() {
    if (_isGameOver) return;
    if (_doubleLetterMode && _firstChangedIndex != null) {
      _firstChangedIndex = null;
      _firstChangedLetter = null;
      _selectedIndex = null;
      notifyListeners();
      return;
    }
    _selectedIndex = null;
    notifyListeners();
  }

  void _triggerError(String message) {
    _errorShakeTick++;
    sound.playError();
    _showFeedback(message, isError: true);
    notifyListeners();
  }

  void _showFeedback(String message, {required bool isError}) {
    _feedbackTimer?.cancel();
    _feedbackText = message;
    _feedbackIsError = isError;
    _feedbackTimer = Timer(const Duration(milliseconds: 1400), () {
      _feedbackText = null;
      notifyListeners();
    });
    notifyListeners();
  }

  void _clearFeedback() {
    _feedbackTimer?.cancel();
    _feedbackText = null;
  }

  Future<void> _finishGame() async {
    if (_isGameOver) return;
    _isGameOver = true;
    _timer?.cancel();
    _timer = null;
    _feedbackTimer?.cancel();

    final isNewRecord = await storage.recordTrainingRun(
      isDaily: variant == TrainingModeVariant.daily,
      date: _startDate,
      wordsProduced: wordsProduced,
      chain: List<String>.from(_chain),
    );

    if (isNewRecord && wordsProduced > 0) {
      sound.playVictory();
    } else {
      sound.playGameOver();
    }

    _result = TrainingGameResult(
      variant: variant,
      chain: List<String>.unmodifiable(_chain),
      wordsProduced: wordsProduced,
      previousBest: _previousBest,
      isNewRecord: isNewRecord,
      jokersUsedCount: _usedJokersInMatch.length,
      durationSeconds: (_elapsedTenths / 10).round(),
    );

    notifyListeners();
  }

  /// Allows user to end the run early (e.g. give up button) and view meanings.
  Future<void> endGameNow() async {
    await _finishGame();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _feedbackTimer?.cancel();
    super.dispose();
  }
}
