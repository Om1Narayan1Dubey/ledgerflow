import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import 'fx_api_service.dart';
import 'fx_repository.dart';

/// Creates the service that talks to the exchange-rate API.
final fxApiServiceProvider = Provider<FxApiService>((ref) {
  return FxApiService();
});

/// Builds the repository with the app database and exchange-rate API service.
final fxRepositoryProvider = Provider<FxRepository>((ref) {
  final AppDatabase database = ref.watch(databaseProvider);
  final FxApiService apiService = ref.watch(fxApiServiceProvider);
  return FxRepository(database, apiService);
});

class BaseCurrencyNotifier extends Notifier<String> {
  /// Starts the app with INR as the default base currency.
  @override
  String build() => 'INR';

  /// Changes the base currency when the input is a different three-letter code.
  void setBaseCurrency(String currencyCode) {
    final String normalized = currencyCode.trim().toUpperCase();
    if (normalized.length == 3 && normalized != state) {
      state = normalized;
    }
  }
}

final baseCurrencyProvider = NotifierProvider<BaseCurrencyNotifier, String>(
  BaseCurrencyNotifier.new,
);

class FxRatesNotifier extends AsyncNotifier<FxRatesSnapshot> {
  /// Loads exchange rates for the currently selected base currency.
  @override
  Future<FxRatesSnapshot> build() async {
    final String baseCurrency = ref.watch(baseCurrencyProvider);
    final FxRepository repository = ref.watch(fxRepositoryProvider);

    return repository.getRates(baseCurrency: baseCurrency);
  }

  /// Fetches the latest rates and updates the notifier with the result.
  Future<void> refreshRates() async {
    final String baseCurrency = ref.read(baseCurrencyProvider);
    final FxRepository repository = ref.read(fxRepositoryProvider);

    state = const AsyncValue.loading();

    final AsyncValue<FxRatesSnapshot> nextState = await AsyncValue.guard(
      () => repository.getRates(baseCurrency: baseCurrency, forceRefresh: true),
    );

    if (!ref.mounted) return;
    state = nextState;
  }
}

final fxRatesProvider = AsyncNotifierProvider<FxRatesNotifier, FxRatesSnapshot>(
  FxRatesNotifier.new,
);
