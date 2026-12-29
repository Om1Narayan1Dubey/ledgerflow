import 'package:drift/drift.dart';

class CachedFxRates extends Table {
  /// Stores the currency used as the conversion starting point.
  TextColumn get baseCurrency => text().withLength(min: 3, max: 3)();

  /// Stores the currency being converted to.
  TextColumn get targetCurrency => text().withLength(min: 3, max: 3)();

  /// Stores the exchange rate from the base to the target currency.
  RealColumn get rate => real()();

  /// Records when the exchange rate was fetched.
  DateTimeColumn get fetchedAt => dateTime()();

  /// Uses the currency pair as the unique row identifier.
  @override
  Set<Column> get primaryKey => {baseCurrency, targetCurrency};
}
