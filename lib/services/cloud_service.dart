import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../models/cloud_models.dart';
import 'dictionary_service.dart';
import 'storage_service.dart';

enum CloudAuthMode {
  localOnly,
  guestCloud,
  linkedAccount,
}

/// Manages Supabase Auth (Anonymous Guest + Google/Apple Linking),
/// cloud profile synchronization, daily score submissions, and leaderboards.
class CloudService extends ChangeNotifier {
  CloudService({
    required this.storage,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final StorageService storage;
  final http.Client _http;

  bool _supabaseInitialized = false;
  bool _isSyncing = false;
  bool _serverReachable = false;
  String _storageSource = 'local'; // 'supabase' | 'local' | 'offline'
  String? _linkedProvider; // 'google' | 'apple' | null
  String? _linkedEmail;
  String? _lastSyncError;

  final Map<LeaderboardKind, LeaderboardPayload> _leaderboards = {};

  bool get isSupabaseEnabled => _supabaseInitialized;
  bool get isSyncing => _isSyncing;
  bool get serverReachable => _serverReachable;
  String get storageSource => _storageSource;
  String? get linkedProvider => _linkedProvider;
  String? get linkedEmail => _linkedEmail;
  String? get lastSyncError => _lastSyncError;

  CloudAuthMode get authMode {
    if (_linkedProvider != null) return CloudAuthMode.linkedAccount;
    if (_supabaseInitialized) return CloudAuthMode.guestCloud;
    return CloudAuthMode.localOnly;
  }

  String get authStatusLabel {
    switch (authMode) {
      case CloudAuthMode.linkedAccount:
        final prov = _linkedProvider == 'apple' ? 'Apple' : 'Google';
        return '$prov Hesabı Bağlı';
      case CloudAuthMode.guestCloud:
        return 'Bulut Misafir Aktif';
      case CloudAuthMode.localOnly:
        return _serverReachable
            ? 'Yerel Sunucu Eşitlendi'
            : 'Yerel Misafir Profili';
    }
  }

  LeaderboardPayload? cachedLeaderboard(LeaderboardKind kind) =>
      _leaderboards[kind];

  /// Initializes Supabase (when keys are configured) and syncs profile with server.
  Future<void> initialize() async {
    if (AppConfig.hasSupabase && !_supabaseInitialized) {
      try {
        await Supabase.initialize(
          url: AppConfig.supabaseUrl,
          publishableKey: AppConfig.supabaseAnonKey,
        );
        _supabaseInitialized = true;
        await _ensureSupabaseSession();
      } catch (e) {
        _lastSyncError = e.toString();
      }
    }

    await syncProfile();
  }

  Future<void> _ensureSupabaseSession() async {
    if (!_supabaseInitialized) return;
    final auth = Supabase.instance.client.auth;
    var user = auth.currentUser;
    if (user == null) {
      final res = await auth.signInAnonymously();
      user = res.user;
    }
    if (user != null) {
      await storage.adoptCloudUserId(user.id);
      _refreshLinkedStatus(user);
    }
  }

  void _refreshLinkedStatus(User user) {
    final isAnon = user.isAnonymous;
    if (!isAnon) {
      final identities = user.identities ?? const [];
      if (identities.any((i) => i.provider == 'apple')) {
        _linkedProvider = 'apple';
      } else if (identities.any((i) => i.provider == 'google')) {
        _linkedProvider = 'google';
      } else {
        _linkedProvider = 'google';
      }
      _linkedEmail = user.email;
    }
    notifyListeners();
  }

  /// Links guest account to Google or Apple via Supabase OAuth.
  /// Returns user-friendly status message.
  Future<String> linkAccount(String provider) async {
    if (!_supabaseInitialized) {
      return 'Bulut hesap bağlama için Supabase anahtarları girildiğinde '
          '${provider == 'apple' ? 'Apple' : 'Google'} girişi anında aktif olur. '
          'Şu an ilerlemen bu cihazda güvenle saklanıyor.';
    }

    try {
      final oauthProvider =
          provider == 'apple' ? OAuthProvider.apple : OAuthProvider.google;
      await Supabase.instance.client.auth.linkIdentity(oauthProvider);
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        _refreshLinkedStatus(user);
      }
      return '${provider == 'apple' ? 'Apple' : 'Google'} hesabı bağlama başlatıldı.';
    } catch (e) {
      return 'Hesap bağlama tamamlanamadı: $e';
    }
  }

  /// Syncs local profile stats & username/avatar with the backend server (and Supabase).
  Future<bool> syncProfile() async {
    _isSyncing = true;
    _lastSyncError = null;
    notifyListeners();

    try {
      final now = DateTime.now();
      final uri = Uri.parse('${storage.serverUrl}/api/profile/sync');
      final response = await _http
          .post(
            uri,
            headers: const {'content-type': 'application/json'},
            body: jsonEncode({
              'userId': storage.playerId,
              'username': storage.hasUsername ? storage.username : 'Misafir',
              'avatarId': storage.avatarId,
              'akce': storage.akce,
              'trophies': storage.trophies,
              'onlineWins': storage.onlineWins,
              'onlineMatches': storage.onlineMatches,
              'bestFreeChain': storage.bestFreeChain,
              'totalWordsProduced': storage.totalWordsProduced,
              'jokers': storage.jokerCountsMap,
              'dailyDateKey': DictionaryService.dailyDateKey(now),
              'dailyBestChain': storage.dailyBestFor(now),
              'weekKey': StorageService.isoWeekKey(now),
              'weeklyTrophies': storage.weeklyTrophiesFor(now),
              'weeklyWins': storage.weeklyWinsFor(now),
              'weeklyMatches': storage.weeklyMatchesFor(now),
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final data =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        _serverReachable = true;
        _storageSource = (data['source'] as String?) ?? 'local';
        final profile = data['profile'];
        if (profile is Map<String, dynamic>) {
          await storage.mergeCloudProfile(profile);
        }
        _isSyncing = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      _serverReachable = false;
      _storageSource = 'offline';
      _lastSyncError = e.toString();
    }

    _isSyncing = false;
    notifyListeners();
    return false;
  }

  /// Submits Antreman or Günün Kelimesi chain length to update leaderboards.
  Future<void> submitTrainingScore({
    required bool isDaily,
    required DateTime date,
    required int chainLength,
  }) async {
    try {
      final uri = Uri.parse('${storage.serverUrl}/api/scores/training');
      await _http
          .post(
            uri,
            headers: const {'content-type': 'application/json'},
            body: jsonEncode({
              'userId': storage.playerId,
              'username': storage.hasUsername ? storage.username : 'Misafir',
              'avatarId': storage.avatarId,
              'mode': isDaily ? 'daily' : 'free',
              'dateKey': DictionaryService.dailyDateKey(date),
              'chainLength': chainLength,
              'totalWords': storage.totalWordsProduced,
            }),
          )
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      // Safe to fail silently offline; local record is already stored
    }
  }

  /// Fetches Global, Weekly, or Daily Word leaderboard from server.
  Future<LeaderboardPayload> fetchLeaderboard(LeaderboardKind kind) async {
    try {
      final todayKey = DictionaryService.dailyDateKey(DateTime.now());
      final uri = Uri.parse('${storage.serverUrl}/api/leaderboards').replace(
        queryParameters: {
          'type': kind.apiValue,
          'userId': storage.playerId,
          if (kind == LeaderboardKind.daily) 'date': todayKey,
        },
      );

      final response = await _http.get(uri).timeout(const Duration(seconds: 20));
      if (response.statusCode == 200) {
        final json =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        final payload = LeaderboardPayload.fromJson(kind, json);
        _leaderboards[kind] = payload;
        _serverReachable = true;
        _storageSource = payload.source;
        notifyListeners();
        return payload;
      }
    } catch (_) {
      _serverReachable = false;
    }

    // Offline fallback showing at least the player's own local stats
    final ownScore = kind == LeaderboardKind.daily
        ? storage.dailyBestFor(DateTime.now())
        : storage.trophies;
    final me = LeaderboardEntry(
      rank: 1,
      userId: storage.playerId,
      username: storage.hasUsername ? storage.username : 'Misafir',
      avatarId: storage.avatarId,
      rankName: storage.currentRank.name,
      score: ownScore,
      trophies: storage.trophies,
      wins: storage.onlineWins,
      matches: storage.onlineMatches,
    );
    final fallback = LeaderboardPayload(
      kind: kind,
      periodKey: kind == LeaderboardKind.daily
          ? DictionaryService.dailyDateKey(DateTime.now())
          : 'offline',
      entries: [me],
      myEntry: me,
      source: 'offline',
    );
    _leaderboards[kind] = fallback;
    notifyListeners();
    return fallback;
  }

  /// Permanently deletes the player's server/cloud profile and resets local data
  /// (required for App Store Guideline 5.1.1(v), Google Play Data Safety & KVKK).
  Future<String> deleteAccountAndData() async {
    final userIdToDelete = storage.playerId;
    var serverDeleted = false;

    try {
      final uri = Uri.parse(
        '${storage.serverUrl}/api/profile/${Uri.encodeComponent(userIdToDelete)}',
      );
      final response = await _http.delete(uri).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        serverDeleted = true;
      }
    } catch (_) {
      // Proceed with local wipe even if server is offline
    }

    if (_supabaseInitialized) {
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {
        // Non-fatal
      }
    }

    _linkedProvider = null;
    _linkedEmail = null;
    _leaderboards.clear();
    await storage.resetAllUserData();

    if (_supabaseInitialized) {
      try {
        await _ensureSupabaseSession();
      } catch (_) {
        // Will recover on next launch
      }
    }

    notifyListeners();
    return serverDeleted
        ? 'Hesabın, bulut kayıtların ve yerel verilerin kalıcı olarak silindi.'
        : 'Yerel verilerin tamamen silindi. Sunucu bağlantısı kurulduğunda yeni misafir profilinle devam edebilirsin.';
  }

  @override
  void dispose() {
    _http.close();
    super.dispose();
  }
}
