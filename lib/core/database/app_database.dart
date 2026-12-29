import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'accounts_table.dart';
import 'budgets_table.dart';
import 'cached_fx_rates_table.dart';
import 'transactions_table.dart';
part 'app_database.g.dart';

@DriftDatabase(tables: [Accounts, Transactions, Budgets, CachedFxRates])
class AppDatabase extends _$AppDatabase {
  /// Opens the app database, using a supplied executor when one is provided.
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  /// Returns the current version of the database schema.
  @override
  int get schemaVersion => 1;

  /// Creates new tables and enables foreign keys when the database opens.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      // Creates every table the first time the database is opened.
      await m.createAll();
    },
    beforeOpen: (OpeningDetails details) async {
      // Makes SQLite enforce foreign-key relationships.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Opens the local Drift database used by the app.
  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'ledgerflow_db');
  }
}
