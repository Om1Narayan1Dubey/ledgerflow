import 'package:drift/drift.dart';

class Accounts extends Table {
  /// Creates the auto-incrementing identifier for each account.
  IntColumn get id => integer().autoIncrement()();

  /// Defines the account name and limits its length.
  TextColumn get name => text().withLength(min: 1, max: 50)();

  /// Stores the kind of account, such as bank, cash, or credit card.
  TextColumn get type => text()();

  /// Stores the account currency and defaults it to INR.
  TextColumn get currencyCode =>
      text().withLength(min: 3, max: 3).withDefault(const Constant('INR'))();

  /// Stores the opening balance in the smallest currency unit.
  IntColumn get openingBalanceMinor =>
      integer().withDefault(const Constant(0))();

  /// Records when the account was created.
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
