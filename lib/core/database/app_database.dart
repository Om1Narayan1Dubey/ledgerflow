import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'accounts_table.dart';
import 'budgets_table.dart';
import 'cached_fx_rates_table.dart';
import 'transactions_table.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Accounts, Transactions, Budgets, CachedFxRates])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'ledgerflow_db');
  }
}
