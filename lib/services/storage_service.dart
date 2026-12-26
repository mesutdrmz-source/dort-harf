import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/joker_type.dart';
import '../models/rank_tier.dart';
import 'dictionary_service.dart';

/// Local persistent storage for player profile, records, jokers, online stats, and preferences.
class StorageService extends ChangeNotifier {
  StorageService._(this._prefs);

  final SharedPreferences? _prefs;
  final Map<String, Object> _memory = {};
  final Random _random = Random();

  static const _kPlayerId = 'player_unique_id';
  static const _kUsername = 'player_username';
  static const _kAvatarId = 'player_avatar_id';
  static const _kAkce = 'player_akce_balance';
  static const _kAkceInitialized = 'akce_initialized_v1';
  static const _kTrophies = 'player_trophies';
  static const _kOnlineWins = 'online_wins';
  static const _kOnlineMatches = 'online_matches';
  static const _kBestFreeChain = 'best_free_chain';
  static const _kTotalGames = 'total_training_games';
  static const _kTotalWords = 'total_words_produced';
  static const _kDiscoveredWords = 'discovered_words_list';
  static const _kSoundEnabled = 'sound_enabled';
  static const _kHapticsEnabled = 'haptics_enabled';
  static const _kJokersInitialized = 'jokers_initialized_v1';
  static const _kSelectedLoadout = 'selected_online_loadout';
  static const _kServerUrl = 'online_server_url';
  static const _kCompletedGamesForAd = 'completed_games_for_ad_count';
  static const _kTutorialSeen = 'how_to_play_tutorial_seen_v1';

  static const String defaultServerUrl = AppConfig.serverUrl;

  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    final service = StorageService._(prefs);
    await service._ensureInitialized();
    return service;
  }

  /// In-memory instance for unit tests.
  factory StorageService.inMemory() {
    final service = StorageService._(null);
    service._memory[_kPlayerId] = 'test_player_1';
    for (final joker in JokerType.values) {
      service._memory[_jokerKey(joker)] = 3;
    }
    service._memory[_kSelectedLoadout] = const [
      'pass',
      'extra_time',
      'double_letter',
    ];
    service._memory[_kJokersInitialized] = true;
    service._memory[_kAkce] = 100;
    service._memory[_kAkceInitialized] = true;
    service._memory[_kTutorialSeen] = true;
    return service;
  }

  static String _jokerKey(JokerType type) => 'joker_count_${type.id}';
  static String _dailyBestKey(DateTime date) =>
      'daily_best_${DictionaryService.dailyDateKey(date)}';

  /// ISO 8601 week key matching server (`YYYY-Www`), e.g. `2026-W52`.
  static String isoWeekKey(DateTime date) {
    final utc = DateTime.utc(date.year, date.month, date.day);
    final dayNum = utc.weekday; // 1=Mon..7=Sun
    final thursday = utc.add(Duration(days: 4 - dayNum));
    final yearStart = DateTime.utc(thursday.year, 1, 1);
    final weekNo = ((thursday.difference(yearStart).inDays + 1) / 7).ceil();
    return '${thursday.year}-W${weekNo.toString().padLeft(2, '0')}';
  }

  static String _weeklyTrophiesKey(DateTime date) =>
      'weekly_trophies_${isoWeekKey(date)}';
  static String _weeklyWinsKey(DateTime date) =>
      'weekly_wins_${isoWeekKey(date)}';
  static String _weeklyMatchesKey(DateTime date) =>
      'weekly_matches_${isoWeekKey(date)}';

  Future<void> _ensureInitialized() async {
    if (_getString(_kPlayerId, '').isEmpty) {
      final id =
          'p_${DateTime.now().millisecondsSinceEpoch}_${_random.nextInt(99999)}';
      await _setString(_kPlayerId, id);
    }
    if (!_getBool(_kJokersInitialized, false)) {
      for (final joker in JokerType.values) {
        await _setInt(_jokerKey(joker), 3);
      }
      await _setStringList(
        _kSelectedLoadout,
        const ['pass', 'extra_time', 'double_letter'],
      );
      await _setBool(_kJokersInitialized, true);
    }
    if (!_getBool(_kAkceInitialized, false)) {
      await _setInt(_kAkce, 100);
      await _setBool(_kAkceInitialized, true);
    }
  }

  String _getString(String key, String fallback) {
    return _prefs?.getString(key) ?? (_memory[key] as String? ?? fallback);
  }

  int _getInt(String key, int fallback) {
    return _prefs?.getInt(key) ?? (_memory[key] as int? ?? fallback);
  }

  bool _getBool(String key, bool fallback) {
    return _prefs?.getBool(key) ?? (_memory[key] as bool? ?? fallback);
  }

  List<String> _getStringList(String key) {
    return _prefs?.getStringList(key) ??
        ((_memory[key] as List<String>?) ?? const []);
  }

  Future<void> _setString(String key, String value) async {
    _memory[key] = value;
    await _prefs?.setString(key, value);
    notifyListeners();
  }

  Future<void> _setInt(String key, int value) async {
    _memory[key] = value;
    await _prefs?.setInt(key, value);
    notifyListeners();
  }

  Future<void> _setBool(String key, bool value) async {
    _memory[key] = value;
    await _prefs?.setBool(key, value);
    notifyListeners();
  }

  Future<void> _setStringList(String key, List<String> value) async {
    _memory[key] = value;
    await _prefs?.setStringList(key, value);
    notifyListeners();
  }

  String get playerId => _getString(_kPlayerId, 'guest_local');
  String get username => _getString(_kUsername, '');
  bool get hasUsername => username.trim().isNotEmpty;
  String get avatarId => _getString(_kAvatarId, 'quill');
  int get akce => _getInt(_kAkce, 100);
  int get trophies => _getInt(_kTrophies, 0);
  RankTier get currentRank => RankTier.fromTrophies(trophies);

  int get onlineWins => _getInt(_kOnlineWins, 0);
  int get onlineMatches => _getInt(_kOnlineMatches, 0);
  int get onlineWinRate =>
      onlineMatches > 0 ? ((onlineWins * 100) / onlineMatches).round() : 0;

  int get bestFreeChain => _getInt(_kBestFreeChain, 0);
  int get totalGames => _getInt(_kTotalGames, 0);
  int get totalWordsProduced => _getInt(_kTotalWords, 0);
  int get discoveredWordCount => _getStringList(_kDiscoveredWords).length;

  bool get soundEnabled => _getBool(_kSoundEnabled, true);
  bool get hapticsEnabled => _getBool(_kHapticsEnabled, true);
  bool get hasSeenTutorial => _getBool(_kTutorialSeen, false);
  int get completedGamesForAd => _getInt(_kCompletedGamesForAd, 0);

  Future<void> setTutorialSeen(bool seen) async {
    await _setBool(_kTutorialSeen, seen);
  }

  /// Increments and returns the 1-based count of completed games for interstitial pacing.
  Future<int> incrementCompletedGamesForAd() async {
    final next = completedGamesForAd + 1;
    await _setInt(_kCompletedGamesForAd, next);
    return next;
  }

  String get serverUrl {
    final stored = _getString(_kServerUrl, defaultServerUrl).trim();
    return stored.isEmpty ? defaultServerUrl : stored;
  }

  /// Last-selected online 3-joker loadout (smart memory for instant 1-tap play).
  List<JokerType> get selectedLoadout {
    final ids = _getStringList(_kSelectedLoadout);
    final result = <JokerType>[];
    for (final id in ids) {
      final match = JokerType.values.where((j) => j.id == id);
      if (match.isNotEmpty && !result.contains(match.first)) {
        result.add(match.first);
      }
      if (result.length >= 3) break;
    }
    if (result.isEmpty) {
      return const [
        JokerType.pass,
        JokerType.extraTime,
        JokerType.doubleLetter,
      ];
    }
    return result;
  }

  int dailyBestFor(DateTime date) => _getInt(_dailyBestKey(date), 0);
  int weeklyTrophiesFor(DateTime date) => _getInt(_weeklyTrophiesKey(date), 0);
  int weeklyWinsFor(DateTime date) => _getInt(_weeklyWinsKey(date), 0);
  int weeklyMatchesFor(DateTime date) => _getInt(_weeklyMatchesKey(date), 0);

  int jokerCount(JokerType type) => _getInt(_jokerKey(type), 0);

  Map<String, int> get jokerCountsMap => {
        for (final j in JokerType.values) j.id: jokerCount(j),
      };

  int get totalJokerCount =>
      JokerType.values.fold(0, (sum, j) => sum + jokerCount(j));

  Future<void> setUsername(String name) async {
    final cleaned = name.trim();
    if (cleaned.isEmpty) return;
    await _setString(_kUsername, cleaned);
  }

  Future<void> setAvatarId(String id) async {
    final cleaned = id.trim();
    if (cleaned.isEmpty) return;
    await _setString(_kAvatarId, cleaned);
  }

  Future<void> setAkce(int amount) async {
    await _setInt(_kAkce, max(0, amount));
  }

  Future<void> addAkce(int amount) async {
    if (amount <= 0) return;
    await _setInt(_kAkce, akce + amount);
  }

  Future<bool> spendAkce(int amount) async {
    if (amount <= 0) return true;
    if (akce < amount) return false;
    await _setInt(_kAkce, akce - amount);
    return true;
  }

  /// Replaces local guest ID with authenticated Supabase Auth UUID.
  Future<void> adoptCloudUserId(String userId) async {
    final cleaned = userId.trim();
    if (cleaned.isEmpty || cleaned == playerId) return;
    await _setString(_kPlayerId, cleaned);
  }

  /// Applies authoritative server joker inventory after SSV ad reward or purchase.
  Future<void> applyServerInventory(Map<String, dynamic> inventory) async {
    for (final j in JokerType.values) {
      final raw = inventory[j.id];
      if (raw is num && raw.toInt() >= 0) {
        await _setInt(_jokerKey(j), raw.toInt());
      }
    }
  }

  /// Merges canonical cloud profile fields without losing higher local records.
  Future<void> mergeCloudProfile(Map<String, dynamic> profile) async {
    final cloudAkce = (profile['akce'] as num?)?.toInt();
    if (cloudAkce != null && cloudAkce >= 0) {
      await _setInt(_kAkce, cloudAkce);
    }
    final cloudTrophies = (profile['trophies'] as num?)?.toInt();
    if (cloudTrophies != null && cloudTrophies > trophies) {
      await _setInt(_kTrophies, cloudTrophies);
    }
    final cloudWins = (profile['onlineWins'] as num?)?.toInt();
    if (cloudWins != null && cloudWins > onlineWins) {
      await _setInt(_kOnlineWins, cloudWins);
    }
    final cloudMatches = (profile['onlineMatches'] as num?)?.toInt();
    if (cloudMatches != null && cloudMatches > onlineMatches) {
      await _setInt(_kOnlineMatches, cloudMatches);
    }
    final cloudBest = (profile['bestFreeChain'] as num?)?.toInt();
    if (cloudBest != null && cloudBest > bestFreeChain) {
      await _setInt(_kBestFreeChain, cloudBest);
    }
    final cloudWords = (profile['totalWordsProduced'] as num?)?.toInt();
    if (cloudWords != null && cloudWords > totalWordsProduced) {
      await _setInt(_kTotalWords, cloudWords);
    }
    final cloudJokers = profile['jokers'];
    if (cloudJokers is Map<String, dynamic>) {
      await applyServerInventory(cloudJokers);
    }
  }

  Future<void> setServerUrl(String url) async {
    final cleaned = url.trim();
    await _setString(_kServerUrl, cleaned.isEmpty ? defaultServerUrl : cleaned);
  }

  Future<void> setSelectedLoadout(List<JokerType> loadout) async {
    final ids = loadout.take(3).map((j) => j.id).toList();
    await _setStringList(_kSelectedLoadout, ids);
  }

  Future<void> setSoundEnabled(bool enabled) async {
    await _setBool(_kSoundEnabled, enabled);
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    await _setBool(_kHapticsEnabled, enabled);
  }

  Future<bool> consumeJoker(JokerType type) async {
    final current = jokerCount(type);
    if (current <= 0) return false;
    await _setInt(_jokerKey(type), current - 1);
    return true;
  }

  Future<void> addJoker(JokerType type, [int amount = 1]) async {
    final current = jokerCount(type);
    await _setInt(_jokerKey(type), current + amount);
  }

  /// Grants 1 random joker from the 5-joker pool (for rewarded ads).
  Future<JokerType> grantRandomJoker({bool soloOnly = false}) async {
    final pool = soloOnly ? JokerType.soloJokers : JokerType.values;
    final picked = pool[_random.nextInt(pool.length)];
    await addJoker(picked, 1);
    return picked;
  }

  /// Records a completed online or friend match result.
  Future<void> recordOnlineMatchResult({
    required bool isRanked,
    required bool won,
    required int newTrophies,
    required List<String> chainWords,
    required int wordsByMe,
  }) async {
    final previousTrophies = trophies;
    await _setInt(_kOnlineMatches, onlineMatches + 1);
    if (won) {
      await _setInt(_kOnlineWins, onlineWins + 1);
    }
    if (isRanked) {
      final clampedNext = max(0, newTrophies);
      await _setInt(_kTrophies, clampedNext);
      final now = DateTime.now();
      final gainedDelta = clampedNext - previousTrophies;
      final nextWkTrophies = max(0, weeklyTrophiesFor(now) + gainedDelta);
      await _setInt(_weeklyTrophiesKey(now), nextWkTrophies);
      await _setInt(_weeklyMatchesKey(now), weeklyMatchesFor(now) + 1);
      if (won) {
        await _setInt(_weeklyWinsKey(now), weeklyWinsFor(now) + 1);
      }
    }
    if (wordsByMe > 0) {
      await _setInt(_kTotalWords, totalWordsProduced + wordsByMe);
    }

    final discovered = _getStringList(_kDiscoveredWords).toSet();
    final beforeLen = discovered.length;
    discovered.addAll(chainWords);
    if (discovered.length != beforeLen) {
      await _setStringList(_kDiscoveredWords, discovered.toList());
    }
  }

  /// Records a completed training session and returns whether a new record was set.
  Future<bool> recordTrainingRun({
    required bool isDaily,
    required DateTime date,
    required int wordsProduced,
    required List<String> chain,
  }) async {
    await _setInt(_kTotalGames, totalGames + 1);
    await _setInt(_kTotalWords, totalWordsProduced + wordsProduced);

    final discovered = _getStringList(_kDiscoveredWords).toSet();
    final beforeLen = discovered.length;
    discovered.addAll(chain);
    if (discovered.length != beforeLen) {
      await _setStringList(_kDiscoveredWords, discovered.toList());
    }

    var isNewRecord = false;
    if (isDaily) {
      final prev = dailyBestFor(date);
      if (wordsProduced > prev) {
        await _setInt(_dailyBestKey(date), wordsProduced);
        isNewRecord = true;
      }
      if (wordsProduced > bestFreeChain) {
        await _setInt(_kBestFreeChain, wordsProduced);
      }
    } else {
      if (wordsProduced > bestFreeChain) {
        await _setInt(_kBestFreeChain, wordsProduced);
        isNewRecord = true;
      }
    }
    return isNewRecord;
  }

  /// Permanently wipes all local player profile, stats, inventory, and records,
  /// then re-initializes a clean anonymous guest profile.
  Future<void> resetAllUserData() async {
    final preservedServerUrl = serverUrl;
    _memory.clear();
    await _prefs?.clear();

    if (preservedServerUrl != defaultServerUrl) {
      _memory[_kServerUrl] = preservedServerUrl;
      await _prefs?.setString(_kServerUrl, preservedServerUrl);
    }

    await _ensureInitialized();
    notifyListeners();
  }
}
