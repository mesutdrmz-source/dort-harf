import 'joker_type.dart';

JokerType? jokerFromId(String id) {
  for (final j in JokerType.values) {
    if (j.id == id) return j;
  }
  return null;
}

class OnlineChainEntry {
  const OnlineChainEntry({
    required this.word,
    this.byPlayerId,
    this.byUsername,
    this.wasDoubleLetter = false,
  });

  final String word;
  final String? byPlayerId;
  final String? byUsername;
  final bool wasDoubleLetter;

  factory OnlineChainEntry.fromJson(Map<String, dynamic> json) {
    return OnlineChainEntry(
      word: (json['word'] ?? '').toString(),
      byPlayerId: json['byPlayerId']?.toString(),
      byUsername: json['byUsername']?.toString(),
      wasDoubleLetter: json['wasDoubleLetter'] == true,
    );
  }
}

class OnlinePlayerState {
  const OnlinePlayerState({
    required this.id,
    required this.username,
    required this.trophies,
    required this.rankName,
    required this.isBot,
    required this.loadout,
    required this.usedJokers,
    required this.doubleLetterActive,
  });

  final String id;
  final String username;
  final int trophies;
  final String rankName;
  final bool isBot;
  final List<JokerType> loadout;
  final Set<JokerType> usedJokers;
  final bool doubleLetterActive;

  factory OnlinePlayerState.fromJson(Map<String, dynamic> json) {
    final loadoutRaw = (json['loadout'] as List<dynamic>? ?? const []);
    final usedRaw = (json['usedJokers'] as List<dynamic>? ?? const []);
    return OnlinePlayerState(
      id: (json['id'] ?? '').toString(),
      username: (json['username'] ?? 'Oyuncu').toString(),
      trophies: (json['trophies'] as num?)?.toInt() ?? 0,
      rankName: (json['rankName'] ?? 'Acemi').toString(),
      isBot: json['isBot'] == true,
      loadout: loadoutRaw
          .map((e) => jokerFromId(e.toString()))
          .whereType<JokerType>()
          .toList(growable: false),
      usedJokers: usedRaw
          .map((e) => jokerFromId(e.toString()))
          .whereType<JokerType>()
          .toSet(),
      doubleLetterActive: json['doubleLetterActive'] == true,
    );
  }
}

class OnlineMatchState {
  const OnlineMatchState({
    required this.matchId,
    required this.mode,
    required this.roomCode,
    required this.isRanked,
    required this.round,
    required this.turnDurationSeconds,
    required this.remainingSeconds,
    required this.turnEndsAtMs,
    required this.activePlayerId,
    required this.currentWord,
    required this.chain,
    required this.lastMoveWasPass,
    required this.pressureOnNextTurn,
    required this.players,
  });

  final String matchId;
  final String mode; // 'quick' | 'friend'
  final String? roomCode;
  final bool isRanked;
  final int round;
  final double turnDurationSeconds;
  final double remainingSeconds;
  final int turnEndsAtMs;
  final String activePlayerId;
  final String currentWord;
  final List<OnlineChainEntry> chain;
  final bool lastMoveWasPass;
  final bool pressureOnNextTurn;
  final List<OnlinePlayerState> players;

  bool get isFriendMode => mode == 'friend';

  OnlinePlayerState? playerById(String id) {
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  OnlinePlayerState? opponentOf(String myId) {
    for (final p in players) {
      if (p.id != myId) return p;
    }
    return null;
  }

  factory OnlineMatchState.fromJson(Map<String, dynamic> json) {
    final chainRaw = (json['chain'] as List<dynamic>? ?? const []);
    final playersRaw = (json['players'] as List<dynamic>? ?? const []);
    return OnlineMatchState(
      matchId: (json['matchId'] ?? '').toString(),
      mode: (json['mode'] ?? 'quick').toString(),
      roomCode: json['roomCode']?.toString(),
      isRanked: json['isRanked'] == true,
      round: (json['round'] as num?)?.toInt() ?? 1,
      turnDurationSeconds:
          (json['turnDurationSeconds'] as num?)?.toDouble() ?? 15.0,
      remainingSeconds:
          (json['remainingSeconds'] as num?)?.toDouble() ?? 15.0,
      turnEndsAtMs: (json['turnEndsAtMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch + 15000,
      activePlayerId: (json['activePlayerId'] ?? '').toString(),
      currentWord: (json['currentWord'] ?? 'HAVA').toString(),
      chain: chainRaw
          .map((e) => OnlineChainEntry.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(growable: false),
      lastMoveWasPass: json['lastMoveWasPass'] == true,
      pressureOnNextTurn: json['pressureOnNextTurn'] == true,
      players: playersRaw
          .map((e) => OnlinePlayerState.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(growable: false),
    );
  }
}

class OnlineMatchResult {
  const OnlineMatchResult({
    required this.matchId,
    required this.mode,
    required this.roomCode,
    required this.isRanked,
    required this.winnerId,
    required this.loserId,
    required this.reason,
    required this.chain,
    required this.roundsPlayed,
    required this.trophyDeltaByPlayer,
    required this.newTrophiesByPlayer,
  });

  final String matchId;
  final String mode;
  final String? roomCode;
  final bool isRanked;
  final String winnerId;
  final String loserId;
  final String reason; // 'timeout' | 'disconnect' | 'forfeit'
  final List<OnlineChainEntry> chain;
  final int roundsPlayed;
  final Map<String, int> trophyDeltaByPlayer;
  final Map<String, int> newTrophiesByPlayer;

  bool get isFriendMode => mode == 'friend';

  factory OnlineMatchResult.fromJson(Map<String, dynamic> json) {
    final chainRaw = (json['chain'] as List<dynamic>? ?? const []);
    final deltas = <String, int>{};
    final newT = <String, int>{};
    (json['trophyDeltaByPlayer'] as Map? ?? const {}).forEach((k, v) {
      deltas[k.toString()] = (v as num?)?.toInt() ?? 0;
    });
    (json['newTrophiesByPlayer'] as Map? ?? const {}).forEach((k, v) {
      newT[k.toString()] = (v as num?)?.toInt() ?? 0;
    });

    return OnlineMatchResult(
      matchId: (json['matchId'] ?? '').toString(),
      mode: (json['mode'] ?? 'quick').toString(),
      roomCode: json['roomCode']?.toString(),
      isRanked: json['isRanked'] == true,
      winnerId: (json['winnerId'] ?? '').toString(),
      loserId: (json['loserId'] ?? '').toString(),
      reason: (json['reason'] ?? 'timeout').toString(),
      chain: chainRaw
          .map((e) => OnlineChainEntry.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(growable: false),
      roundsPlayed: (json['roundsPlayed'] as num?)?.toInt() ?? 1,
      trophyDeltaByPlayer: deltas,
      newTrophiesByPlayer: newT,
    );
  }
}
