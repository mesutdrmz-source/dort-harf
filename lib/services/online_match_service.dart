import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../models/joker_type.dart';
import '../models/online_models.dart';
import '../models/rank_tier.dart';
import 'sound_service.dart';
import 'storage_service.dart';
import 'turkish_utils.dart';

enum OnlineConnectionPhase {
  idle,
  connecting,
  queueWaiting,
  friendWaiting,
  inMatch,
  matchEnded,
  error,
}

/// Manages real-time Socket.io communication, turn countdown, and online game state.
class OnlineMatchService extends ChangeNotifier {
  OnlineMatchService({
    required this.storage,
    required this.sound,
  });

  final StorageService storage;
  final SoundService sound;

  io.Socket? _socket;
  Timer? _clockTimer;
  Timer? _feedbackTimer;

  OnlineConnectionPhase _phase = OnlineConnectionPhase.idle;
  String? _connectionError;
  String? _friendRoomCode;

  OnlineMatchState? _matchState;
  OnlineMatchResult? _matchResult;
  Set<String> _rematchVotes = {};

  // Local interactive tile state (during player's turn)
  int? _selectedIndex;
  int? _hintedIndex;
  int? _firstChangedIndex;
  String? _firstChangedLetter;

  // Live local timer synced to server remainingSeconds
  double _displayRemainingSeconds = 15.0;
  DateTime _lastSyncLocalTime = DateTime.now();
  double _lastSyncedSeconds = 15.0;
  int? _lastCountdownTickSecond;

  // Rank promotion tracking across match completion
  RankTier? _promotedFromRank;
  RankTier? _promotedToRank;

  // UI feedback & animation triggers
  int _errorShakeTick = 0;
  int _bonusTick = 0;
  double _lastBonusSeconds = 0;
  String? _bannerText;
  bool _bannerIsError = false;
  bool _pressureActiveThisTurn = false;
  bool _resultRecordedForMatch = false;
  final Set<JokerType> _locallyConsumedJokers = {};

  // Getters
  OnlineConnectionPhase get phase => _phase;
  String? get connectionError => _connectionError;
  String? get friendRoomCode => _friendRoomCode;
  OnlineMatchState? get matchState => _matchState;
  OnlineMatchResult? get matchResult => _matchResult;
  Set<String> get rematchVotes => Set.unmodifiable(_rematchVotes);

  String get myPlayerId => storage.playerId;

  bool get isMyTurn =>
      _matchState != null && _matchState!.activePlayerId == myPlayerId;

  OnlinePlayerState? get me => _matchState?.playerById(myPlayerId);
  OnlinePlayerState? get opponent => _matchState?.opponentOf(myPlayerId);

  bool get isDoubleLetterActive => me?.doubleLetterActive == true;

  int? get selectedIndex => _selectedIndex;
  int? get hintedIndex => _hintedIndex;
  int? get firstChangedIndex => _firstChangedIndex;

  double get displayRemainingSeconds => _displayRemainingSeconds;
  double get timerProgress {
    final total = _matchState?.turnDurationSeconds ?? 15.0;
    if (total <= 0) return 0;
    return (_displayRemainingSeconds / total).clamp(0.0, 1.0);
  }

  int get errorShakeTick => _errorShakeTick;
  int get bonusTick => _bonusTick;
  double get lastBonusSeconds => _lastBonusSeconds;
  String? get bannerText => _bannerText;
  bool get bannerIsError => _bannerIsError;
  bool get pressureActiveThisTurn => _pressureActiveThisTurn;
  RankTier? get promotedFromRank => _promotedFromRank;
  RankTier? get promotedToRank => _promotedToRank;

  /// Consumes and clears the latest rank promotion once the celebration dialog is shown.
  ({RankTier from, RankTier to})? takeRankPromotion() {
    if (_promotedFromRank == null || _promotedToRank == null) return null;
    final pair = (from: _promotedFromRank!, to: _promotedToRank!);
    _promotedFromRank = null;
    _promotedToRank = null;
    return pair;
  }

  List<String> get displayLetters {
    final word = _matchState?.currentWord ?? 'HAVA';
    final letters = TurkishUtils.lettersOf(word);
    if (isDoubleLetterActive &&
        _firstChangedIndex != null &&
        _firstChangedLetter != null) {
      letters[_firstChangedIndex!] = _firstChangedLetter!;
    }
    return letters;
  }

  Future<bool> _ensureConnected() async {
    if (_socket != null && _socket!.connected) return true;

    _disconnectSocketOnly();
    _phase = OnlineConnectionPhase.connecting;
    _connectionError = null;
    notifyListeners();

    final completer = Completer<bool>();
    final url = storage.serverUrl;

    final socket = io.io(
      url,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .disableAutoConnect()
          .enableForceNew()
          .setTimeout(5000)
          .build(),
    );

    _socket = socket;
    _attachListeners(socket, completer);
    socket.connect();

    return completer.future.timeout(
      const Duration(seconds: 6),
      onTimeout: () {
        if (!completer.isCompleted) {
          _phase = OnlineConnectionPhase.error;
          _connectionError =
              'Sunucuya bağlanılamadı ($url).\nOyun sunucusunun çalıştığından emin ol.';
          notifyListeners();
        }
        return false;
      },
    );
  }

  void _attachListeners(io.Socket socket, Completer<bool> connectCompleter) {
    socket.onConnect((_) {
      if (!connectCompleter.isCompleted) {
        connectCompleter.complete(true);
      }
    });

    socket.onConnectError((err) {
      _phase = OnlineConnectionPhase.error;
      _connectionError =
          'Sunucuya bağlanılamadı (${storage.serverUrl}).\nLütfen sunucuyu başlatıp tekrar dene.';
      notifyListeners();
      if (!connectCompleter.isCompleted) {
        connectCompleter.complete(false);
      }
    });

    socket.on('queue:waiting', (_) {
      _phase = OnlineConnectionPhase.queueWaiting;
      notifyListeners();
    });

    socket.on('friend:created', (data) {
      final map = Map<String, dynamic>.from(data as Map);
      _friendRoomCode = map['code']?.toString();
      _phase = OnlineConnectionPhase.friendWaiting;
      notifyListeners();
    });

    socket.on('friend:error', (data) {
      final map = Map<String, dynamic>.from(data as Map);
      _showBanner(map['message']?.toString() ?? 'Oda hatası', isError: true);
      sound.playError();
    });

    socket.on('friend:closed', (data) {
      final map = Map<String, dynamic>.from(data as Map);
      _friendRoomCode = null;
      _showBanner(
        map['message']?.toString() ?? 'Arkadaş odası kapandı.',
        isError: true,
      );
      if (_phase == OnlineConnectionPhase.friendWaiting) {
        _phase = OnlineConnectionPhase.idle;
      }
      notifyListeners();
    });

    socket.on('match:found', (data) {
      final state = OnlineMatchState.fromJson(
        Map<String, dynamic>.from(data as Map),
      );
      _matchState = state;
      _matchResult = null;
      _rematchVotes = {};
      _resultRecordedForMatch = false;
      _promotedFromRank = null;
      _promotedToRank = null;
      _lastCountdownTickSecond = null;
      _locallyConsumedJokers.clear();
      _resetLocalSelection();
      _pressureActiveThisTurn = false;
      _syncTimerFromState(state);
      _phase = OnlineConnectionPhase.inMatch;
      sound.playJoker();
      notifyListeners();
    });

    socket.on('match:state', (data) {
      final state = OnlineMatchState.fromJson(
        Map<String, dynamic>.from(data as Map),
      );
      _matchState = state;
      if (!isDoubleLetterActive) {
        _firstChangedIndex = null;
        _firstChangedLetter = null;
      }
      _syncTimerFromState(state);
      notifyListeners();
    });

    socket.on('match:turn_changed', (data) {
      final map = Map<String, dynamic>.from(data as Map);
      final state = OnlineMatchState.fromJson(
        Map<String, dynamic>.from(map['state'] as Map),
      );
      final jokerTriggered = map['jokerTriggered']?.toString();
      final actorId = map['actorId']?.toString();
      final pressureApplied = map['pressureApplied'] == true;

      _matchState = state;
      _resetLocalSelection();
      _pressureActiveThisTurn = pressureApplied;
      _syncTimerFromState(state);
      _consumeNewlyUsedJokers(state);

      if (jokerTriggered == 'pass') {
        sound.playJoker();
        _showBanner(
          actorId == myPlayerId
              ? 'PAS kullandın! Sıra rakibe geçti.'
              : 'Rakip PAS kullandı! Sıra sende.',
          isError: false,
        );
      } else if (pressureApplied) {
        sound.playWordAccepted();
        _showBanner(
          isMyTurn
              ? 'BASKI! Bu tur süren kısaldı!'
              : 'Rakibin süresi BASKI ile kısaldı!',
          isError: isMyTurn,
        );
      } else {
        sound.playWordAccepted();
      }
      notifyListeners();
    });

    socket.on('match:word_rejected', (data) {
      final map = Map<String, dynamic>.from(data as Map);
      _errorShakeTick++;
      sound.playError();
      _showBanner(
        map['message']?.toString() ?? 'Geçersiz kelime!',
        isError: true,
      );
      notifyListeners();
    });

    socket.on('match:joker_rejected', (data) {
      final map = Map<String, dynamic>.from(data as Map);
      sound.playError();
      _showBanner(
        map['message']?.toString() ?? 'Joker kullanılamadı.',
        isError: true,
      );
      notifyListeners();
    });

    socket.on('match:hint_result', (data) {
      final map = Map<String, dynamic>.from(data as Map);
      final pos = (map['position'] as num?)?.toInt();
      if (pos != null && pos >= 0 && pos <= 3) {
        _hintedIndex = pos;
        _selectedIndex = pos;
        sound.playJoker();
        _showBanner('İpucu: ${pos + 1}. harfi değiştirebilirsin!',
            isError: false);
        notifyListeners();
      }
    });

    socket.on('match:joker_used', (data) {
      final map = Map<String, dynamic>.from(data as Map);
      final state = OnlineMatchState.fromJson(
        Map<String, dynamic>.from(map['state'] as Map),
      );
      final jokerStr = map['joker']?.toString();
      final msg = map['message']?.toString() ?? 'Joker kullanıldı!';

      _matchState = state;
      _syncTimerFromState(state);
      _consumeNewlyUsedJokers(state);

      if (jokerStr == 'extra_time') {
        _lastBonusSeconds = 5.0;
        _bonusTick++;
      }
      sound.playJoker();
      _showBanner(msg, isError: false);
      notifyListeners();
    });

    socket.on('match:opponent_disconnected', (data) {
      final map = Map<String, dynamic>.from(data as Map);
      final grace = (map['graceSeconds'] as num?)?.toInt() ?? 8;
      _showBanner(
        'Rakibin bağlantısı koptu ($grace sn içinde dönmezse kazanırsın)...',
        isError: false,
      );
    });

    socket.on('match:ended', (data) {
      final result = OnlineMatchResult.fromJson(
        Map<String, dynamic>.from(data as Map),
      );
      _stopClock();
      _matchResult = result;
      _phase = OnlineConnectionPhase.matchEnded;
      _resetLocalSelection();

      final won = result.winnerId == myPlayerId;
      if (!_resultRecordedForMatch) {
        _resultRecordedForMatch = true;
        final prevRank = storage.currentRank;
        final newTrophies =
            result.newTrophiesByPlayer[myPlayerId] ?? storage.trophies;
        final nextRank =
            result.isRanked ? RankTier.fromTrophies(newTrophies) : prevRank;
        if (result.isRanked && nextRank.level > prevRank.level) {
          _promotedFromRank = prevRank;
          _promotedToRank = nextRank;
        }
        final myWordsCount =
            result.chain.where((e) => e.byPlayerId == myPlayerId).length;
        storage.recordOnlineMatchResult(
          isRanked: result.isRanked,
          won: won,
          newTrophies: newTrophies,
          chainWords: result.chain.map((e) => e.word).toList(),
          wordsByMe: myWordsCount,
        );
      }

      if (won) {
        sound.playVictory();
      } else {
        sound.playGameOver();
      }

      notifyListeners();
    });

    socket.on('match:rematch_status', (data) {
      final map = Map<String, dynamic>.from(data as Map);
      final list = (map['votedPlayerIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toSet();
      _rematchVotes = list;
      notifyListeners();
    });
  }

  /// Syncs locally owned joker stock whenever server marks one of our jokers used.
  void _consumeNewlyUsedJokers(OnlineMatchState state) {
    final myState = state.playerById(myPlayerId);
    if (myState == null) return;
    for (final j in myState.usedJokers) {
      if (!_locallyConsumedJokers.contains(j)) {
        _locallyConsumedJokers.add(j);
        storage.consumeJoker(j);
      }
    }
  }

  void _syncTimerFromState(OnlineMatchState state) {
    _lastSyncedSeconds = state.remainingSeconds;
    _displayRemainingSeconds = state.remainingSeconds;
    _lastSyncLocalTime = DateTime.now();
    if (state.remainingSeconds.ceil() > 3) {
      _lastCountdownTickSecond = null;
    }

    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final elapsed =
          DateTime.now().difference(_lastSyncLocalTime).inMilliseconds / 1000.0;
      _displayRemainingSeconds =
          (_lastSyncedSeconds - elapsed).clamp(0.0, 99.0);
      final ceilSec = _displayRemainingSeconds.ceil();
      if (isMyTurn && ceilSec <= 3 && ceilSec >= 1) {
        if (_lastCountdownTickSecond != ceilSec) {
          _lastCountdownTickSecond = ceilSec;
          sound.playTimerTick(urgent: ceilSec == 1);
        }
      } else if (ceilSec > 3 || !isMyTurn) {
        _lastCountdownTickSecond = null;
      }
      notifyListeners();
    });
  }

  void _stopClock() {
    _clockTimer?.cancel();
    _clockTimer = null;
  }

  void _resetLocalSelection() {
    _selectedIndex = null;
    _hintedIndex = null;
    _firstChangedIndex = null;
    _firstChangedLetter = null;
  }

  List<String> _validLoadoutIds(List<JokerType> loadout) {
    return loadout
        .where((j) => storage.jokerCount(j) > 0)
        .take(3)
        .map((j) => j.id)
        .toList();
  }

  Future<void> joinQuickMatch(List<JokerType> loadout) async {
    await storage.setSelectedLoadout(loadout);
    final ok = await _ensureConnected();
    if (!ok) return;

    _friendRoomCode = null;
    _matchState = null;
    _matchResult = null;
    _socket?.emit('queue:join', {
      'playerId': storage.playerId,
      'username': storage.hasUsername ? storage.username : 'Misafir',
      'trophies': storage.trophies,
      'loadout': _validLoadoutIds(loadout),
    });
  }

  void leaveQueue() {
    _socket?.emit('queue:leave');
    _phase = OnlineConnectionPhase.idle;
    notifyListeners();
  }

  Future<void> createFriendRoom(List<JokerType> loadout) async {
    await storage.setSelectedLoadout(loadout);
    final ok = await _ensureConnected();
    if (!ok) return;

    _matchState = null;
    _matchResult = null;
    _socket?.emit('friend:create', {
      'playerId': storage.playerId,
      'username': storage.hasUsername ? storage.username : 'Misafir',
      'trophies': storage.trophies,
      'loadout': _validLoadoutIds(loadout),
    });
  }

  Future<void> joinFriendRoom(String code, List<JokerType> loadout) async {
    final cleanCode = code.trim();
    if (cleanCode.length < 4) {
      _showBanner('Lütfen geçerli davet kodunu gir!', isError: true);
      return;
    }
    await storage.setSelectedLoadout(loadout);
    final ok = await _ensureConnected();
    if (!ok) return;

    _friendRoomCode = cleanCode;
    _socket?.emit('friend:join', {
      'code': cleanCode,
      'playerId': storage.playerId,
      'username': storage.hasUsername ? storage.username : 'Misafir',
      'trophies': storage.trophies,
      'loadout': _validLoadoutIds(loadout),
    });
  }

  void leaveFriendRoom() {
    _socket?.emit('friend:leave');
    _friendRoomCode = null;
    _phase = OnlineConnectionPhase.idle;
    notifyListeners();
  }

  /// Selects a wooden letter tile (0..3) during the player's turn.
  void selectTile(int index) {
    if (!isMyTurn || index < 0 || index > 3) return;
    _selectedIndex = index;
    sound.playTileTap();
    notifyListeners();
  }

  /// Handles Turkish keyboard letter tap during online turn.
  void inputLetter(String rawLetter) {
    if (!isMyTurn || _matchState == null) return;
    final letter = TurkishUtils.toUpperTr(rawLetter);

    if (_selectedIndex == null) {
      _showBanner('Önce değiştirmek istediğin harfe dokun!', isError: false);
      return;
    }

    final idx = _selectedIndex!;
    final currentWord = _matchState!.currentWord;
    final baseLetters = TurkishUtils.lettersOf(currentWord);

    if (isDoubleLetterActive) {
      if (_firstChangedIndex == null || _firstChangedIndex == idx) {
        if (baseLetters[idx] == letter) {
          _firstChangedIndex = null;
          _firstChangedLetter = null;
          notifyListeners();
          return;
        }
        _firstChangedIndex = idx;
        _firstChangedLetter = letter;
        _selectedIndex = null;
        sound.playTileTap();
        _showBanner('Şimdi 2. harfi seç ve değiştir!', isError: false);
        notifyListeners();
        return;
      }

      if (baseLetters[idx] == letter) return;
      final working = List<String>.from(baseLetters);
      working[_firstChangedIndex!] = _firstChangedLetter!;
      working[idx] = letter;
      final candidate = working.join();
      _socket?.emit('match:submit_word', {'word': candidate});
      return;
    }

    // Standard 1-letter change
    if (baseLetters[idx] == letter) return;
    final candidate = TurkishUtils.replaceAt(currentWord, idx, letter);
    _socket?.emit('match:submit_word', {'word': candidate});
  }

  void clearSelection() {
    if (isDoubleLetterActive && _firstChangedIndex != null) {
      _firstChangedIndex = null;
      _firstChangedLetter = null;
      _selectedIndex = null;
      notifyListeners();
      return;
    }
    _selectedIndex = null;
    notifyListeners();
  }

  void useJoker(JokerType joker) {
    if (!isMyTurn) {
      _showBanner('Jokerleri sadece kendi sıranda kullanabilirsin!',
          isError: false);
      return;
    }
    _socket?.emit('match:use_joker', {'joker': joker.id});
  }

  void forfeitMatch() {
    _socket?.emit('match:forfeit');
  }

  void requestRematch() {
    _socket?.emit('match:rematch');
  }

  void _showBanner(String text, {required bool isError}) {
    _feedbackTimer?.cancel();
    _bannerText = text;
    _bannerIsError = isError;
    _feedbackTimer = Timer(const Duration(milliseconds: 2200), () {
      _bannerText = null;
      notifyListeners();
    });
    notifyListeners();
  }

  void _disconnectSocketOnly() {
    _stopClock();
    _socket?.dispose();
    _socket = null;
  }

  void disconnectAll() {
    _feedbackTimer?.cancel();
    _disconnectSocketOnly();
    _friendRoomCode = null;
    _matchState = null;
    _matchResult = null;
    _rematchVotes = {};
    _phase = OnlineConnectionPhase.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    _disconnectSocketOnly();
    super.dispose();
  }
}
