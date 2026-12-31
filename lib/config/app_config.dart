import 'package:flutter/foundation.dart';

/// Centralized Phase 3 runtime configuration via `--dart-define`.
///
/// Running locally without any flags automatically uses safe dev/local modes
/// (local server storage, Google official AdMob test IDs, and simulated store).
/// Providing real keys switches seamlessly to production Supabase, AdMob, and RevenueCat.
class AppConfig {
  const AppConfig._();

  // Online game & REST backend URL (points to live Render server by default; override with --dart-define=SERVER_URL=...)
  static const String serverUrl = String.fromEnvironment(
    'SERVER_URL',
    defaultValue: 'https://dort-harf-server.onrender.com',
  );

  // Supabase (public client keys — safe for mobile/web client)
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool get hasSupabase =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  // Raw --dart-define values (empty when not provided)
  static const String _envAndroidRewarded = String.fromEnvironment(
    'ADMOB_ANDROID_REWARDED_ID',
    defaultValue: '',
  );
  static const String _envIosRewarded = String.fromEnvironment(
    'ADMOB_IOS_REWARDED_ID',
    defaultValue: '',
  );
  static const String _envAndroidInterstitial = String.fromEnvironment(
    'ADMOB_ANDROID_INTERSTITIAL_ID',
    defaultValue: '',
  );
  static const String _envIosInterstitial = String.fromEnvironment(
    'ADMOB_IOS_INTERSTITIAL_ID',
    defaultValue: '',
  );

  // Official Google test Ad Unit IDs (always used in debug/dev when no env is set)
  static const String _testAndroidRewarded =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testIosRewarded =
      'ca-app-pub-3940256099942544/1712485313';
  static const String _testAndroidInterstitial =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testIosInterstitial =
      'ca-app-pub-3940256099942544/4411468910';

  // Verified live AdMob Ad Unit IDs (public identifiers, release fallback only)
  static const String _liveAndroidRewarded =
      'ca-app-pub-2404119063400566/4191913794';
  static const String _liveAndroidInterstitial =
      'ca-app-pub-2404119063400566/1361039199';
  static const String _liveIosRewarded =
      'ca-app-pub-2404119063400566/3787060435';
  static const String _liveIosInterstitial =
      'ca-app-pub-2404119063400566/3851984512';

  static String _resolveAdUnitId({
    required String envValue,
    required String testFallback,
    String? releaseFallback,
  }) {
    final cleaned = envValue.trim();
    if (cleaned.startsWith('ca-app-pub-') && cleaned.contains('/')) {
      return cleaned;
    }
    if (kReleaseMode && releaseFallback != null) {
      return releaseFallback;
    }
    return testFallback;
  }

  // Google AdMob Rewarded Ad Unit IDs
  static String get admobAndroidRewardedUnitId => _resolveAdUnitId(
    envValue: _envAndroidRewarded,
    testFallback: _testAndroidRewarded,
    releaseFallback: _liveAndroidRewarded,
  );
  static String get admobIosRewardedUnitId => _resolveAdUnitId(
    envValue: _envIosRewarded,
    testFallback: _testIosRewarded,
    releaseFallback: _liveIosRewarded,
  );

  // Google AdMob Interstitial Ad Unit IDs
  static String get admobAndroidInterstitialUnitId => _resolveAdUnitId(
    envValue: _envAndroidInterstitial,
    testFallback: _testAndroidInterstitial,
    releaseFallback: _liveAndroidInterstitial,
  );
  static String get admobIosInterstitialUnitId => _resolveAdUnitId(
    envValue: _envIosInterstitial,
    testFallback: _testIosInterstitial,
    releaseFallback: _liveIosInterstitial,
  );

  // RevenueCat Public SDK API Keys
  static const String revenueCatAndroidKey = String.fromEnvironment(
    'REVENUECAT_ANDROID_KEY',
    defaultValue: '',
  );
  static const String revenueCatIosKey = String.fromEnvironment(
    'REVENUECAT_IOS_KEY',
    defaultValue: '',
  );

  static bool get hasRevenueCatAndroid => revenueCatAndroidKey.trim().isNotEmpty;
  static bool get hasRevenueCatIos => revenueCatIosKey.trim().isNotEmpty;

  // RevenueCat / Store Product Identifiers (4 Oyun Akçesi packs)
  static const String akce100ProductId = 'dort_harf_akce_100';
  static const String akce300ProductId = 'dort_harf_akce_300';
  static const String akce750ProductId = 'dort_harf_akce_750';
  static const String akce2000ProductId = 'dort_harf_akce_2000';
}
