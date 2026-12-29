import 'package:dio/dio.dart';

class FxApiService {
  FxApiService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://api.frankfurter.dev/v2',

              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
            ),
          );

  final Dio _dio;

  /// Fetches exchange rates from the remote API and returns them by currency.
  Future fetchLatestRates({
    required String baseCurrency,
    List<String>? targetCurrencies,
  }) async {
    final String normalizedBase = baseCurrency.trim().toUpperCase();

    final Map<String, dynamic> queryParams = <String, dynamic>{
      'base': normalizedBase,
    };

    if (targetCurrencies != null && targetCurrencies.isNotEmpty) {
      final List<String> filteredTargets = targetCurrencies
          .map((String code) => code.trim().toUpperCase())
          .where((String code) => code.isNotEmpty && code != normalizedBase)
          .toList();

      if (filteredTargets.isEmpty) {
        return <String, double>{normalizedBase: 1.0};
      }

      queryParams['quotes'] = filteredTargets.join(',');
    }

    final Response<dynamic> response = await _dio.get<dynamic>(
      '/rates',
      queryParameters: queryParams,
    );

    final dynamic rawData = response.data;
    if (rawData is! List) {
      throw const FormatException('Unexpected FX API response format');
    }

    final Map<String, double> rates = <String, double>{normalizedBase: 1.0};

    for (final dynamic item in rawData) {
      if (item is Map) {
        final Object? quote = item['quote'];
        final Object? rate = item['rate'];

        if (quote is String && rate is num) {
          rates[quote.toUpperCase()] = rate.toDouble();
        }
      }
    }

    return rates;
  }
}
