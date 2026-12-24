import 'package:dort_harf/services/monetization_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('interstitial cadence shows on games 1, 3, 5, 7 and skips even games', () {
    expect(MonetizationService.shouldShowInterstitialForGame(0), isFalse);
    expect(MonetizationService.shouldShowInterstitialForGame(1), isTrue);
    expect(MonetizationService.shouldShowInterstitialForGame(2), isFalse);
    expect(MonetizationService.shouldShowInterstitialForGame(3), isTrue);
    expect(MonetizationService.shouldShowInterstitialForGame(4), isFalse);
    expect(MonetizationService.shouldShowInterstitialForGame(5), isTrue);
    expect(MonetizationService.shouldShowInterstitialForGame(6), isFalse);
    expect(MonetizationService.shouldShowInterstitialForGame(7), isTrue);
  });
}
