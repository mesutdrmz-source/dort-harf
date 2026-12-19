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

  // Google AdMob Rewarded Ad Unit IDs (default to Google's official test IDs!)
  static const String admobAndroidRewardedUnitId = String.fromEnvironment(
    'ADMOB_ANDROID_REWARDED_ID',
    defaultValue: 'ca-app-pub-3940256099942544/5224354917',
  );
  static const String admobIosRewardedUnitId = String.fromEnvironment(
    'ADMOB_IOS_REWARDED_ID',
    defaultValue: 'ca-app-pub-3940256099942544/1712485313',
  );

  // Google AdMob Interstitial Ad Unit IDs (default to Google's official test IDs!)
  static const String admobAndroidInterstitialUnitId = String.fromEnvironment(
    'ADMOB_ANDROID_INTERSTITIAL_ID',
    defaultValue: 'ca-app-pub-3940256099942544/1033173712',
  );
  static const String admobIosInterstitialUnitId = String.fromEnvironment(
    'ADMOB_IOS_INTERSTITIAL_ID',
    defaultValue: 'ca-app-pub-3940256099942544/4411468910',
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
