import 'package:dort_harf/services/monetization_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('interstitial cadence shows every 3 games (3, 6, 9, 12)', () {
    expect(MonetizationService.shouldShowInterstitialForGame(0), isFalse);
    expect(MonetizationService.shouldShowInterstitialForGame(1), isFalse);
    expect(MonetizationService.shouldShowInterstitialForGame(2), isFalse);
    expect(MonetizationService.shouldShowInterstitialForGame(3), isTrue);
    expect(MonetizationService.shouldShowInterstitialForGame(4), isFalse);
    expect(MonetizationService.shouldShowInterstitialForGame(5), isFalse);
    expect(MonetizationService.shouldShowInterstitialForGame(6), isTrue);
    expect(MonetizationService.shouldShowInterstitialForGame(7), isFalse);
    expect(MonetizationService.shouldShowInterstitialForGame(8), isFalse);
    expect(MonetizationService.shouldShowInterstitialForGame(9), isTrue);
    expect(MonetizationService.shouldShowInterstitialForGame(12), isTrue);
  });
}
