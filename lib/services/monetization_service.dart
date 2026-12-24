import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:http/http.dart' as http;
import 'package:purchases_flutter/purchases_flutter.dart';

import '../config/app_config.dart';
import '../models/cloud_models.dart';
import '../models/joker_type.dart';
import 'cloud_service.dart';
import 'storage_service.dart';

/// Handles Google AdMob Rewarded Ads (SSV), RevenueCat Oyun Akçesi packs (4 packs),
/// and individual Joker purchases with Oyun Akçesi (non-pay-to-win).
class MonetizationService extends ChangeNotifier {
  MonetizationService({
    required this.storage,
    required this.cloud,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final StorageService storage;
  final CloudService cloud;
  final http.Client _http;

  bool _adMobReady = false;
  bool _revenueCatReady = false;
  bool _isLoadingAd = false;
  bool _isLoadingInterstitial = false;
  bool _pendingInterstitialRetry = false;
  bool _isPurchasing = false;
  RewardedAd? _rewardedAd;
  InterstitialAd? _interstitialAd;
  DateTime? _interstitialLoadedAt;
  Completer<RewardedAd?>? _rewardedLoadCompleter;
  Completer<InterstitialAd?>? _interstitialLoadCompleter;

  List<AkcePackProduct> _akcePacks = const [
    AkcePackProduct(
      id: AppConfig.akce100ProductId,
      title: 'Avuç Akçe',
      akceAmount: 100,
      priceLabel: '₺19,99',
      imageAsset: 'assets/images/akce_pack_1.jpg',
    ),
    AkcePackProduct(
      id: AppConfig.akce300ProductId,
      title: 'Akçe Kesesi',
      akceAmount: 300,
      priceLabel: '₺49,99',
      imageAsset: 'assets/images/chest_pack_5.jpg',
      badge: '+%20 Avantaj',
    ),
    AkcePackProduct(
      id: AppConfig.akce750ProductId,
      title: 'Tüccar Sandığı',
      akceAmount: 750,
      priceLabel: '₺99,99',
      imageAsset: 'assets/images/chest_pack_15.jpg',
      badge: 'En Popüler',
      isHighlighted: true,
    ),
    AkcePackProduct(
      id: AppConfig.akce2000ProductId,
      title: 'Hazine Sandığı',
      akceAmount: 2000,
      priceLabel: '₺219,99',
      imageAsset: 'assets/images/akce_pack_4.jpg',
      badge: 'En Avantajlı',
      isHighlighted: true,
    ),
  ];

  final Map<String, Package> _rcPackagesByProductId = {};

  bool get isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool get isAdMobLive => _adMobReady;
  bool get isRevenueCatLive => _revenueCatReady;
  bool get isLoadingAd => _isLoadingAd;
  bool get isPurchasing => _isPurchasing;
  List<AkcePackProduct> get akcePacks => List.unmodifiable(_akcePacks);

  String get _rewardedAdUnitId =>
      defaultTargetPlatform == TargetPlatform.iOS
          ? AppConfig.admobIosRewardedUnitId
          : AppConfig.admobAndroidRewardedUnitId;

  String get _interstitialAdUnitId =>
      defaultTargetPlatform == TargetPlatform.iOS
          ? AppConfig.admobIosInterstitialUnitId
          : AppConfig.admobAndroidInterstitialUnitId;

  /// Shows an interstitial on game #1, skips #2, shows on #3, skips #4, etc.
  static bool shouldShowInterstitialForGame(int completedGameNumber) {
    if (completedGameNumber <= 0) return false;
    return completedGameNumber.isOdd;
  }

  Future<void> initialize() async {
    if (isMobilePlatform) {
      await _initAdMob();
      await _initRevenueCat();
    }
  }

  Future<void> _initAdMob() async {
    try {
      await MobileAds.instance.initialize();
      _adMobReady = true;
      notifyListeners();
    } catch (_) {
      _adMobReady = false;
    }
  }

  bool get _hasFreshInterstitial {
    if (_interstitialAd == null || _interstitialLoadedAt == null) return false;
    return DateTime.now().difference(_interstitialLoadedAt!) <
        const Duration(minutes: 50);
  }

  /// Preloads an interstitial only when the upcoming match is eligible to show one.
  /// Avoids wasteful app-launch ad requests that lower AdMob Show Rate.
  void prepareInterstitialIfNextGameShows() {
    if (!_adMobReady) return;
    final nextGameNumber = storage.completedGamesForAd + 1;
    if (!shouldShowInterstitialForGame(nextGameNumber) &&
        !_pendingInterstitialRetry) {
      return;
    }
    _loadInterstitialAd();
  }

  Future<InterstitialAd?> _loadInterstitialAd() {
    if (!_adMobReady) return Future.value(null);
    if (_hasFreshInterstitial) return Future.value(_interstitialAd);
    if (_interstitialAd != null) {
      _interstitialAd?.dispose();
      _interstitialAd = null;
      _interstitialLoadedAt = null;
    }
    if (_isLoadingInterstitial && _interstitialLoadCompleter != null) {
      return _interstitialLoadCompleter!.future;
    }

    _isLoadingInterstitial = true;
    final completer = Completer<InterstitialAd?>();
    _interstitialLoadCompleter = completer;

    InterstitialAd.load(
      adUnitId: _interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _interstitialLoadedAt = DateTime.now();
          _isLoadingInterstitial = false;
          if (!completer.isCompleted) completer.complete(ad);
        },
        onAdFailedToLoad: (_) {
          _interstitialAd = null;
          _interstitialLoadedAt = null;
          _isLoadingInterstitial = false;
          if (!completer.isCompleted) completer.complete(null);
        },
      ),
    );
    return completer.future;
  }

  /// Records a completed match/run and shows an interstitial on games 1, 3, 5, 7...
  /// If an eligible ad is not ready yet, waits briefly and retries on the next match
  /// instead of silently skipping a full cycle.
  Future<bool> maybeShowInterstitialAfterGame() async {
    final gameNum = await storage.incrementCompletedGamesForAd();
    final shouldShow =
        shouldShowInterstitialForGame(gameNum) || _pendingInterstitialRetry;
    if (!shouldShow) {
      return false;
    }
    if (!_adMobReady) {
      _pendingInterstitialRetry = true;
      return false;
    }

    InterstitialAd? ad = _hasFreshInterstitial ? _interstitialAd : null;
    if (ad == null) {
      try {
        ad = await _loadInterstitialAd().timeout(
          const Duration(milliseconds: 2500),
          onTimeout: () => null,
        );
      } catch (_) {
        ad = null;
      }
    }

    if (ad == null) {
      _pendingInterstitialRetry = true;
      return false;
    }

    _interstitialAd = null;
    _interstitialLoadedAt = null;
    final showCompleter = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        _pendingInterstitialRetry = false;
        if (!showCompleter.isCompleted) showCompleter.complete(true);
      },
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!showCompleter.isCompleted) showCompleter.complete(true);
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _pendingInterstitialRetry = true;
        if (!showCompleter.isCompleted) showCompleter.complete(false);
      },
    );
    await ad.show();
    return showCompleter.future.timeout(
      const Duration(seconds: 2),
      onTimeout: () => true,
    );
  }

  Future<RewardedAd?> _loadRewardedAd() {
    if (!_adMobReady) return Future.value(null);
    if (_rewardedAd != null) return Future.value(_rewardedAd);
    if (_isLoadingAd && _rewardedLoadCompleter != null) {
      return _rewardedLoadCompleter!.future;
    }

    _isLoadingAd = true;
    notifyListeners();
    final completer = Completer<RewardedAd?>();
    _rewardedLoadCompleter = completer;

    RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isLoadingAd = false;
          ad.setServerSideOptions(
            ServerSideVerificationOptions(userId: storage.playerId),
          );
          notifyListeners();
          if (!completer.isCompleted) completer.complete(ad);
        },
        onAdFailedToLoad: (_) {
          _rewardedAd = null;
          _isLoadingAd = false;
          notifyListeners();
          if (!completer.isCompleted) completer.complete(null);
        },
      ),
    );
    return completer.future;
  }

  Future<void> _initRevenueCat() async {
    final key = defaultTargetPlatform == TargetPlatform.iOS
        ? AppConfig.revenueCatIosKey
        : AppConfig.revenueCatAndroidKey;
    if (key.trim().isEmpty) return;

    try {
      final config = PurchasesConfiguration(key)..appUserID = storage.playerId;
      await Purchases.configure(config);
      _revenueCatReady = true;

      final offerings = await Purchases.getOfferings();
      final current = offerings.current;
      if (current != null) {
        final updated = <AkcePackProduct>[];
        for (final base in _akcePacks) {
          Package? matched;
          for (final pkg in current.availablePackages) {
            final normalizedId = pkg.storeProduct.identifier.split(':').first;
            if (normalizedId == base.id) {
              matched = pkg;
              break;
            }
          }
          if (matched != null) {
            _rcPackagesByProductId[base.id] = matched;
            updated.add(
              AkcePackProduct(
                id: base.id,
                title: base.title,
                akceAmount: base.akceAmount,
                priceLabel: matched.storeProduct.priceString,
                imageAsset: base.imageAsset,
                badge: base.badge,
                isHighlighted: base.isHighlighted,
                isLiveStorePrice: true,
              ),
            );
          } else {
            updated.add(base);
          }
        }
        _akcePacks = updated;
      }
      notifyListeners();
    } catch (_) {
      _revenueCatReady = false;
    }
  }

  /// Shows a real AdMob Rewarded Ad on mobile (with SSV userId),
  /// loading on-demand so we never burn unused app-launch requests.
  /// Falls back to server dev reward on Web / simulator.
  Future<RewardGrantResult> watchRewardedAdForRandomJoker() async {
    if (_adMobReady) {
      RewardedAd? ad = _rewardedAd;
      if (ad == null) {
        try {
          ad = await _loadRewardedAd().timeout(
            const Duration(seconds: 7),
            onTimeout: () => null,
          );
        } catch (_) {
          ad = null;
        }
      }

      if (ad != null) {
        _rewardedAd = null;
        final completer = Completer<bool>();

        ad.fullScreenContentCallback = FullScreenContentCallback(
          onAdDismissedFullScreenContent: (ad) {
            ad.dispose();
            if (!completer.isCompleted) completer.complete(false);
          },
          onAdFailedToShowFullScreenContent: (ad, _) {
            ad.dispose();
            if (!completer.isCompleted) completer.complete(false);
          },
        );

        await ad.show(
          onUserEarnedReward: (_, _) {
            if (!completer.isCompleted) completer.complete(true);
          },
        );

        final earned = await completer.future;
        if (!earned) {
          return const RewardGrantResult(
            success: false,
            message: 'Reklam sonuna kadar izlenmediği için ödül verilmedi.',
          );
        }

        await Future<void>.delayed(const Duration(milliseconds: 900));
        var synced = await cloud.syncProfile();
        if (!synced) {
          await Future<void>.delayed(const Duration(milliseconds: 1200));
          synced = await cloud.syncProfile();
        }
        if (synced) {
          return const RewardGrantResult(
            success: true,
            message:
                'Ödüllü reklam doğrulandı! Rastgele +1 joker çantana eklendi.',
          );
        }
        if (kReleaseMode && isMobilePlatform) {
          return const RewardGrantResult(
            success: true,
            message:
                'Reklam tamamlandı! Jokerin birkaç saniye içinde hesabına yansıyacaktır.',
          );
        }
      }
    }

    if (kReleaseMode && isMobilePlatform) {
      return const RewardGrantResult(
        success: false,
        message:
            'Ödüllü reklam şu an yüklenemedi, birkaç saniye sonra tekrar dene.',
      );
    }

    return _claimServerDevReward();
  }

  Future<RewardGrantResult> _claimServerDevReward() async {
    try {
      final uri = Uri.parse('${storage.serverUrl}/api/rewards/admob/dev-claim');
      final response = await _http
          .post(
            uri,
            headers: const {'content-type': 'application/json'},
            body: jsonEncode({
              'userId': storage.playerId,
              'transactionId':
                  'web_ad_${DateTime.now().millisecondsSinceEpoch}',
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        final inventory = data['inventory'];
        if (inventory is Map<String, dynamic>) {
          await storage.applyServerInventory(inventory);
        }
        final grantedId = data['jokerGranted'] as String?;
        final joker = JokerType.values.firstWhere(
          (j) => j.id == grantedId,
          orElse: () => JokerType.extraTime,
        );
        return RewardGrantResult(
          success: true,
          message: '+1 ${joker.title} jokeri kazandın!',
          grantedJokers: {joker: 1},
          isSimulated: true,
        );
      }
    } catch (_) {
      // Fallback to local grant if offline
    }

    final localGranted = await storage.grantRandomJoker();
    return RewardGrantResult(
      success: true,
      message: '+1 ${localGranted.title} jokeri kazandın! (Yerel mod)',
      grantedJokers: {localGranted: 1},
      isSimulated: true,
    );
  }

  /// Purchases one of the 4 Oyun Akçesi packs via RevenueCat (mobile)
  /// or via server dev-purchase ledger (Web / local dev).
  Future<RewardGrantResult> purchaseAkcePack(AkcePackProduct pack) async {
    if (_isPurchasing) {
      return const RewardGrantResult(
        success: false,
        message: 'İşlem zaten devam ediyor...',
      );
    }

    _isPurchasing = true;
    notifyListeners();

    try {
      if (kReleaseMode && isMobilePlatform) {
        if (!_revenueCatReady || !_rcPackagesByProductId.containsKey(pack.id)) {
          await _initRevenueCat();
        }
        if (!_revenueCatReady || !_rcPackagesByProductId.containsKey(pack.id)) {
          return const RewardGrantResult(
            success: false,
            message:
                'Mağaza ürünleri şu an yüklenemedi. İnternet bağlantını kontrol edip tekrar dene.',
          );
        }
      }

      if (_revenueCatReady && _rcPackagesByProductId.containsKey(pack.id)) {
        final pkg = _rcPackagesByProductId[pack.id]!;
        await Purchases.purchase(PurchaseParams.package(pkg));
        await Future<void>.delayed(const Duration(milliseconds: 900));
        await cloud.syncProfile();
        return RewardGrantResult(
          success: true,
          message: '${pack.title} alındı! +${pack.akceAmount} Akçe eklendi.',
          akceGranted: pack.akceAmount,
        );
      }

      // Web / Local dev simulation through identical server ledger
      final uri = Uri.parse('${storage.serverUrl}/api/store/dev-purchase');
      final response = await _http
          .post(
            uri,
            headers: const {'content-type': 'application/json'},
            body: jsonEncode({
              'userId': storage.playerId,
              'productId': pack.id,
              'transactionId':
                  'web_rc_${pack.id}_${DateTime.now().millisecondsSinceEpoch}',
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        final balance = (data['akceBalance'] as num?)?.toInt();
        if (balance != null) {
          await storage.setAkce(balance);
        } else {
          await storage.addAkce(pack.akceAmount);
        }
        return RewardGrantResult(
          success: true,
          message: '${pack.title} alındı! +${pack.akceAmount} Akçe eklendi.',
          akceGranted: pack.akceAmount,
          isSimulated: true,
        );
      }

      // Offline local fallback
      await storage.addAkce(pack.akceAmount);
      return RewardGrantResult(
        success: true,
        message:
            '${pack.title} eklendi! (+${pack.akceAmount} Akçe • Test modu)',
        akceGranted: pack.akceAmount,
        isSimulated: true,
      );
    } catch (e) {
      return RewardGrantResult(
        success: false,
        message: 'Satın alma tamamlanamadı: $e',
      );
    } finally {
      _isPurchasing = false;
      notifyListeners();
    }
  }

  /// Spends Oyun Akçesi to buy an individual joker of the player's choice.
  Future<RewardGrantResult> buyJokerWithAkce(
    JokerType joker, {
    int quantity = 1,
  }) async {
    final totalCost = joker.akcePrice * quantity;
    if (storage.akce < totalCost) {
      return RewardGrantResult(
        success: false,
        message:
            'Yetersiz Akçe! ${joker.title} için $totalCost Akçe gerekiyor.',
      );
    }

    if (_isPurchasing) {
      return const RewardGrantResult(
        success: false,
        message: 'İşlem zaten devam ediyor...',
      );
    }

    _isPurchasing = true;
    notifyListeners();

    try {
      final uri = Uri.parse('${storage.serverUrl}/api/store/buy-joker');
      final response = await _http
          .post(
            uri,
            headers: const {'content-type': 'application/json'},
            body: jsonEncode({
              'userId': storage.playerId,
              'jokerId': joker.id,
              'quantity': quantity,
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        final balance = (data['akceBalance'] as num?)?.toInt();
        if (balance != null) {
          await storage.setAkce(balance);
        }
        final inventory = data['inventory'];
        if (inventory is Map<String, dynamic>) {
          await storage.applyServerInventory(inventory);
        }
        return RewardGrantResult(
          success: true,
          message: '+$quantity ${joker.title} jokeri alındı (-$totalCost Akçe)',
          grantedJokers: {joker: quantity},
        );
      }

      if (response.statusCode == 400) {
        final data =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        return RewardGrantResult(
          success: false,
          message: (data['error'] as String?) ?? 'Yetersiz Akçe bakiyesi.',
        );
      }
    } catch (_) {
      // Offline local fallback
    } finally {
      _isPurchasing = false;
      notifyListeners();
    }

    final spent = await storage.spendAkce(totalCost);
    if (!spent) {
      return RewardGrantResult(
        success: false,
        message: 'Yetersiz Akçe! $totalCost Akçe gerekiyor.',
      );
    }
    await storage.addJoker(joker, quantity);
    return RewardGrantResult(
      success: true,
      message: '+$quantity ${joker.title} jokeri alındı (-$totalCost Akçe)',
      grantedJokers: {joker: quantity},
      isSimulated: true,
    );
  }

  @override
  void dispose() {
    _rewardedAd?.dispose();
    _interstitialAd?.dispose();
    _http.close();
    super.dispose();
  }
}
