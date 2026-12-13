import 'package:drift/drift.dart';
import 'accounts_table.dart';

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get accountId =>
      integer().references(Accounts, #id, onDelete: KeyAction.cascade)();

  TextColumn get type => text()();

  TextColumn get category => text().withLength(min: 1, max: 40)();

  TextColumn get note => text().nullable()();

  IntColumn get originalAmountMinor => integer()();

  TextColumn get originalCurrency => text().withLength(min: 3, max: 3)();

  RealColumn get fxRateToBase => real().withDefault(const Constant(1.0))();

  IntColumn get baseAmountMinor => integer()();

  DateTimeColumn get transactionDate => dateTime()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
