import 'package:drift/drift.dart';

class CachedFxRates extends Table {
  TextColumn get baseCurrency => text().withLength(min: 3, max: 3)();

  TextColumn get targetCurrency => text().withLength(min: 3, max: 3)();

  RealColumn get rate => real()();

  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {baseCurrency, targetCurrency};
}
