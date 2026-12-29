import 'package:drift/drift.dart';
import '../../core/database/app_database.dart';

class TransactionRepository {
  const TransactionRepository(this._db);

  final AppDatabase _db;

  /// Watches every transaction with the newest entries first.
  Stream<List<Transaction>> watchAllTransactions() {
    return (_db.select(_db.transactions)..orderBy([
          (tbl) => OrderingTerm.desc(tbl.transactionDate),
          (tbl) => OrderingTerm.desc(tbl.createdAt),
        ]))
        .watch();
  }

  /// Watches transactions for one account with the newest entries first.
  Stream<List<Transaction>> watchTransactionsByAccount(int accountId) {
    return (_db.select(_db.transactions)
          ..where((tbl) => tbl.accountId.equals(accountId))
          ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.transactionDate),
            (tbl) => OrderingTerm.desc(tbl.createdAt),
          ]))
        .watch();
  }

  /// Saves a transaction after cleaning its text fields.
  Future<int> addTransaction({
    required int accountId,

    required String type,

    required String category,

    String? note,

    required int originalAmountMinor,

    required String originalCurrency,

    double fxRateToBase = 1.0,

    required int baseAmountMinor,

    required DateTime transactionDate,
  }) {
    final String? trimmedNote = note?.trim();
    final String? cleanedNote = (trimmedNote == null || trimmedNote.isEmpty)
        ? null
        : trimmedNote;

    return _db
        .into(_db.transactions)
        .insert(
          TransactionsCompanion.insert(
            accountId: accountId,
            type: type,
            category: category.trim(),
            note: Value(cleanedNote),
            originalAmountMinor: originalAmountMinor,
            originalCurrency: originalCurrency.trim().toUpperCase(),
            fxRateToBase: Value(fxRateToBase),
            baseAmountMinor: baseAmountMinor,
            transactionDate: transactionDate,
          ),
        );
  }

  /// Deletes the transaction with the given identifier.
  Future<int> deleteTransaction(int id) {
    return (_db.delete(
      _db.transactions,
    )..where((tbl) => tbl.id.equals(id))).go();
  }

  /// Inserts a previously deleted transaction back into the database.
  Future<int> restoreTransaction(Transaction entry) {
    return _db.into(_db.transactions).insert(entry.toCompanion(false));
  }
}
