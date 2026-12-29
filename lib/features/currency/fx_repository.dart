import 'package:drift/drift.dart';

import '../../core/database/app_database.dart';

import 'fx_api_service.dart';

class FxRatesSnapshot {
  const FxRatesSnapshot({
    required this.baseCurrency,
    required this.rates,
    required this.updatedAt,
    required this.isFromCache,
  });

  final String baseCurrency;

  final Map<String, double> rates;

  final DateTime? updatedAt;

  final bool isFromCache;

  /// Converts a source currency into the selected base currency.
  double? rateToBase(String fromCurrency) {
    final String code = fromCurrency.trim().toUpperCase();

    if (code == baseCurrency) return 1.0;

    final double? baseToTarget = rates[code];

    if (baseToTarget == null || baseToTarget <= 0) return null;

    return 1.0 / baseToTarget;
  }
}

class FxRepository {
  const FxRepository(this._db, this._apiService);

  static const List<String> defaultSupportedCurrencies = [
    'INR',
    'USD',
    'EUR',
    'GBP',
  ];

  static const Duration cacheTtl = Duration(hours: 24);

  final AppDatabase _db;
  final FxApiService _apiService;

  /// Loads rates from cache when possible and refreshes them from the API when needed.
  Future<FxRatesSnapshot> getRates({
    required String baseCurrency,
    List<String> targetCurrencies = defaultSupportedCurrencies,
    bool forceRefresh = false,
  }) async {
    final String normalizedBase = baseCurrency.trim().toUpperCase();
    final DateTime now = DateTime.now();

    final Set<String> neededTargets = targetCurrencies
        .map((String code) => code.trim().toUpperCase())
        .where((String code) => code.isNotEmpty && code != normalizedBase)
        .toSet();

    if (neededTargets.isEmpty) {
      return FxRatesSnapshot(
        baseCurrency: normalizedBase,
        rates: <String, double>{normalizedBase: 1.0},
        updatedAt: now,
        isFromCache: true,
      );
    }

    final List<CachedFxRate> cachedRows = await _readCachedRows(normalizedBase);
    final Map<String, double> cachedMap = _buildRatesMap(
      normalizedBase,
      cachedRows,
    );

    DateTime? oldestFetch;
    DateTime? latestFetch;
    for (final CachedFxRate row in cachedRows) {
      if (oldestFetch == null || row.fetchedAt.isBefore(oldestFetch)) {
        oldestFetch = row.fetchedAt;
      }
      if (latestFetch == null || row.fetchedAt.isAfter(latestFetch)) {
        latestFetch = row.fetchedAt;
      }
    }

    final bool hasAllTargets = neededTargets.every(cachedMap.containsKey);
    final bool isCacheFresh =
        oldestFetch != null &&
        now.difference(oldestFetch) < cacheTtl &&
        hasAllTargets;

    if (!forceRefresh && isCacheFresh) {
      return FxRatesSnapshot(
        baseCurrency: normalizedBase,
        rates: cachedMap,
        updatedAt: latestFetch,
        isFromCache: true,
      );
    }

    try {
      final Map<String, double> liveRates = await _apiService.fetchLatestRates(
        baseCurrency: normalizedBase,
        targetCurrencies: neededTargets.toList(),
      );

      await _saveRatesToCache(
        baseCurrency: normalizedBase,
        rates: liveRates,
        fetchedAt: now,
      );

      final Map<String, double> mergedRates = <String, double>{
        ...cachedMap,
        ...liveRates,
        normalizedBase: 1.0,
      };

      return FxRatesSnapshot(
        baseCurrency: normalizedBase,
        rates: mergedRates,
        updatedAt: now,
        isFromCache: false,
      );
    } catch (_) {
      return FxRatesSnapshot(
        baseCurrency: normalizedBase,
        rates: cachedMap,
        updatedAt: latestFetch,
        isFromCache: true,
      );
    }
  }

  /// Reads cached rates for one base currency from the database.
  Future<List<CachedFxRate>> _readCachedRows(String baseCurrency) {
    return (_db.select(
      _db.cachedFxRates,
    )..where((tbl) => tbl.baseCurrency.equals(baseCurrency))).get();
  }

  /// Converts cached database rows into a map keyed by target currency.
  Map<String, double> _buildRatesMap(
    String baseCurrency,
    List<CachedFxRate> rows,
  ) {
    return <String, double>{
      baseCurrency: 1.0,
      for (final CachedFxRate row in rows) row.targetCurrency: row.rate,
    };
  }

  /// Saves the latest exchange rates to the local cache.
  Future<void> _saveRatesToCache({
    required String baseCurrency,
    required Map<String, double> rates,
    required DateTime fetchedAt,
  }) async {
    final List<CachedFxRatesCompanion> companions = rates.entries
        .where((MapEntry<String, double> entry) => entry.key != baseCurrency)
        .map(
          (MapEntry<String, double> entry) => CachedFxRatesCompanion.insert(
            baseCurrency: baseCurrency,
            targetCurrency: entry.key,
            rate: entry.value,
            fetchedAt: fetchedAt,
          ),
        )
        .toList();

    if (companions.isEmpty) return;

    await _db.batch((Batch batch) {
      batch.insertAllOnConflictUpdate(_db.cachedFxRates, companions);
    });
  }
}
