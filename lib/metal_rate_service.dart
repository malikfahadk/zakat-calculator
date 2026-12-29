/// Auto gold/silver rates — no daily manual entry.
///
/// Primary source : SarafaRate JSON (Pakistan sarafa rate, free,
///                  no API key). Gold = Karachi bazaar board rate
///                  when it is today's, otherwise the association
///                  24K rate. Silver = association rate. Both are
///                  quoted per tola, so divide by 11.664 for grams.
/// Fallback       : international spot (Gold-API.com, USD per troy
///                  ounce) converted with USD->PKR
///                  (open.er-api.com). Usually a few percent below
///                  the local sarafa rate, so it is only a backup.
/// Offline        : the last successfully fetched rate is cached in
///                  a small file in the app cache folder and reused;
///                  manual editing in the UI always remains possible.
///                  (No native plugin, so the release APK build
///                  stays plugin-free.)
///
/// Credit: show "Rate: SarafaRate" (https://sarafarate.com/) where
/// the rate appears, as required by the source's terms.
library;

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

const double tolaGrams = 11.664;
const double troyOunceGrams = 31.1034768;
const double nisabGoldGrams = 87.48;
const double nisabSilverGrams = 612.36;

class MetalRates {
  const MetalRates({
    required this.goldPerGram,
    required this.silverPerGram,
    required this.source,
    required this.rateDate,
    required this.fetchedAt,
    this.isFromCache = false,
  });

  /// PKR per gram.
  final double goldPerGram;
  final double silverPerGram;

  /// Human-readable source, shown in the UI.
  final String source;

  /// Date the rate belongs to (Pakistan time, date only).
  final DateTime rateDate;

  final DateTime fetchedAt;
  final bool isFromCache;

  /// Nisab amount in PKR for the selected standard.
  double nisab({required bool silverBased}) => silverBased
      ? nisabSilverGrams * silverPerGram
      : nisabGoldGrams * goldPerGram;

  MetalRates asCached() => MetalRates(
    goldPerGram: goldPerGram,
    silverPerGram: silverPerGram,
    source: source,
    rateDate: rateDate,
    fetchedAt: fetchedAt,
    isFromCache: true,
  );

  Map<String, dynamic> toJson() => {
    'goldPerGram': goldPerGram,
    'silverPerGram': silverPerGram,
    'source': source,
    'rateDate': rateDate.toIso8601String(),
    'fetchedAt': fetchedAt.toIso8601String(),
  };

  factory MetalRates.fromJson(Map<String, dynamic> json) => MetalRates(
    goldPerGram: (json['goldPerGram'] as num).toDouble(),
    silverPerGram: (json['silverPerGram'] as num).toDouble(),
    source: json['source'] as String,
    rateDate: DateTime.parse(json['rateDate'] as String),
    fetchedAt: DateTime.parse(json['fetchedAt'] as String),
    isFromCache: true,
  );
}

/// Parse a SarafaRate `rate.json` response. Exposed for unit tests.
MetalRates parseSarafaRate(Map<String, dynamic> data, {DateTime? now}) {
  final gold24Tola = (data['gold24Tola'] as num).toDouble();
  final silverTola = (data['silverTola'] as num).toDouble();
  if (gold24Tola <= 0 || silverTola <= 0) {
    throw const FormatException('Unexpected SarafaRate response');
  }
  final associationDate = data['date'] as String;
  final board = data['board'] as Map<String, dynamic>?;
  final useBoard =
      board != null &&
      (board['rate'] as num) > 0 &&
      (board['date'] as String).compareTo(associationDate) >= 0;
  final goldTola = useBoard ? (board['rate'] as num).toDouble() : gold24Tola;
  final rateDate = DateTime.parse(
    useBoard ? board['date'] as String : associationDate,
  );
  return MetalRates(
    goldPerGram: goldTola / tolaGrams,
    silverPerGram: silverTola / tolaGrams,
    source: useBoard
        ? 'Rate: SarafaRate bazaar board ${board['date']} ${board['time']}'
        : 'Rate: SarafaRate association rate $associationDate',
    rateDate: rateDate,
    fetchedAt: now ?? DateTime.now(),
  );
}

/// Convert international spot prices to PKR per gram. For unit tests.
MetalRates parseInternationalRate({
  required double goldUsdPerOunce,
  required double silverUsdPerOunce,
  required double pkrPerUsd,
  DateTime? now,
}) {
  if (goldUsdPerOunce <= 0 || silverUsdPerOunce <= 0 || pkrPerUsd <= 0) {
    throw const FormatException('Unexpected fallback response');
  }
  final today = now ?? DateTime.now();
  return MetalRates(
    goldPerGram: goldUsdPerOunce / troyOunceGrams * pkrPerUsd,
    silverPerGram: silverUsdPerOunce / troyOunceGrams * pkrPerUsd,
    source: 'International spot converted to PKR (backup source)',
    rateDate: DateTime(today.year, today.month, today.day),
    fetchedAt: today,
  );
}

class MetalRateService {
  const MetalRateService();

  static File get _cacheFile =>
      File('${Directory.systemTemp.path}/zakat_auto_rates.json');

  /// Fetch today's rates. Throws if both sources are unreachable.
  Future<MetalRates> fetchRates() async {
    try {
      final data = await _getJson('https://sarafarate.com/rate.json');
      return parseSarafaRate(data);
    } catch (_) {
      return _fetchInternationalRate();
    }
  }

  Future<MetalRates> _fetchInternationalRate() async {
    final results = await Future.wait([
      _getJson('https://api.gold-api.com/price/XAU'),
      _getJson('https://api.gold-api.com/price/XAG'),
      _getJson('https://open.er-api.com/v6/latest/USD'),
    ]);
    return parseInternationalRate(
      goldUsdPerOunce: (results[0]['price'] as num).toDouble(),
      silverUsdPerOunce: (results[1]['price'] as num).toDouble(),
      pkrPerUsd: ((results[2]['rates'] as Map<String, dynamic>)['PKR'] as num)
          .toDouble(),
    );
  }

  Future<Map<String, dynamic>> _getJson(String url) async {
    final response = await http
        .get(Uri.parse(url), headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('$url -> HTTP ${response.statusCode}');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// Last successfully fetched rates, or null if none saved yet.
  Future<MetalRates?> loadCachedRates() async {
    try {
      final file = _cacheFile;
      // Sync IO on a tiny file: async file IO never completes inside
      // widget tests' fake-async zone and leaves the spinner running.
      if (!file.existsSync()) return null;
      final raw = file.readAsStringSync();
      return MetalRates.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveRates(MetalRates rates) async {
    try {
      _cacheFile.writeAsStringSync(jsonEncode(rates.toJson()));
    } catch (_) {
      // Caching is best-effort; a failure must not break the app.
    }
  }
}
