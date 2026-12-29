import 'package:drift/drift.dart';
import '../../core/database/app_database.dart';

/// Handles all local SQLite read, upsert, delete, and undo-restore operations for budgets
class BudgetRepository {
  const BudgetRepository(this._db);

  final AppDatabase _db;

  /// Streams all category budgets for a specific year and month, sorted alphabetically
  Stream<List<Budget>> watchBudgetsForMonth({
    required int year,
    required int month,
  }) {
    return (_db.select(_db.budgets)
          ..where((tbl) => tbl.year.equals(year) & tbl.month.equals(month))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.category)]))
        .watch();
  }

  /// Creates a monthly category budget or updates its limitMinor in place if one already exists
  Future<int> upsertBudget({
    required String category,

    required int limitMinor,

    required int month,

    required int year,
  }) {
    final String cleanedCategory = category.trim();

    return _db
        .into(_db.budgets)
        .insert(
          BudgetsCompanion.insert(
            category: cleanedCategory,
            limitMinor: limitMinor,
            month: month,
            year: year,
          ),
          onConflict: DoUpdate(
            (_) => BudgetsCompanion(limitMinor: Value(limitMinor)),

            target: [_db.budgets.category, _db.budgets.month, _db.budgets.year],
          ),
        );
  }

  /// Deletes a single budget row by its primary key ID and returns the deleted row count
  Future<int> deleteBudget(int id) {
    return (_db.delete(_db.budgets)..where((tbl) => tbl.id.equals(id))).go();
  }

  /// Re-inserts a previously deleted Budget row intact (ready for Swipe-to-Delete Undo)
  Future<int> restoreBudget(Budget entry) {
    return _db.into(_db.budgets).insert(entry.toCompanion(false));
  }
}
