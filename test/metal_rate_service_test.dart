import 'package:flutter_test/flutter_test.dart';
import 'package:zakat_calculator/metal_rate_service.dart';

void main() {
  group('parseSarafaRate', () {
    test('uses Karachi bazaar board gold rate when it is today', () {
      final rates = parseSarafaRate({
        'date': '2026-12-29',
        'gold24Tola': 384436,
        'silverTola': 4755,
        'board': {'date': '2026-12-29', 'time': '16:10', 'rate': 395500},
      });

      // 395500 / 11.664 = 33907.75, 4755 / 11.664 = 407.66
      expect(rates.goldPerGram, closeTo(33907.75, 0.01));
      expect(rates.silverPerGram, closeTo(407.66, 0.01));
      expect(rates.source, contains('SarafaRate'));
      expect(rates.rateDate, DateTime(2026, 12, 29));
    });

    test('falls back to association rate when board is stale', () {
      final rates = parseSarafaRate({
        'date': '2026-12-29',
        'gold24Tola': 384436,
        'silverTola': 4755,
        'board': {'date': '2026-12-28', 'time': '16:10', 'rate': 395500},
      });

      // 384436 / 11.664 = 32959.19
      expect(rates.goldPerGram, closeTo(32959.19, 0.01));
    });

    test('nisab amounts use 612.36 g silver and 87.48 g gold', () {
      final rates = parseSarafaRate({
        'date': '2026-12-29',
        'gold24Tola': 384436,
        'silverTola': 4755,
        'board': {'date': '2026-12-29', 'time': '16:10', 'rate': 395500},
      });

      expect(
        rates.nisab(silverBased: true).round(),
        (612.36 * 4755 / 11.664).round(),
      );
      expect(
        rates.nisab(silverBased: false).round(),
        (87.48 * 395500 / 11.664).round(),
      );
    });
  });

  group('parseInternationalRate', () {
    test('converts USD per troy ounce to PKR per gram', () {
      final rates = parseInternationalRate(
        goldUsdPerOunce: 3561.97,
        silverUsdPerOunce: 41.46,
        pkrPerUsd: 276.68,
      );

      expect(rates.goldPerGram, closeTo(31685, 1));
      expect(rates.silverPerGram, closeTo(369, 1));
    });
  });
}
