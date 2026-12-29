import 'package:drift/drift.dart';
import 'accounts_table.dart';

class Transactions extends Table {
  /// Creates the auto-incrementing identifier for each transaction.
  IntColumn get id => integer().autoIncrement()();

  /// Links the transaction to its account and removes it with that account.
  IntColumn get accountId =>
      integer().references(Accounts, #id, onDelete: KeyAction.cascade)();

  /// Stores whether the transaction is income or an expense.
  TextColumn get type => text()();

  /// Stores the category assigned to the transaction.
  TextColumn get category => text().withLength(min: 1, max: 40)();

  /// Stores an optional note about the transaction.
  TextColumn get note => text().nullable()();

  /// Stores the original amount in the smallest currency unit.
  IntColumn get originalAmountMinor => integer()();

  /// Stores the currency used for the original amount.
  TextColumn get originalCurrency => text().withLength(min: 3, max: 3)();

  /// Stores the exchange rate used to convert the amount to the base currency.
  RealColumn get fxRateToBase => real().withDefault(const Constant(1.0))();

  /// Stores the converted amount in the smallest base-currency unit.
  IntColumn get baseAmountMinor => integer()();

  /// Stores the date on which the transaction happened.
  DateTimeColumn get transactionDate => dateTime()();

  /// Records when the transaction row was created.
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
