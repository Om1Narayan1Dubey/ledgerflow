import 'package:drift/drift.dart';
import '../../core/database/app_database.dart';

class AccountRepository {
  const AccountRepository(this._db);

  final AppDatabase _db;

  Stream<List<Account>> watchAllAccounts() {
    return (_db.select(
      _db.accounts,
    )..orderBy([(tbl) => OrderingTerm.asc(tbl.createdAt)])).watch();
  }

  Future<int> addAccount({
    required String name,
    required String type,
    required String currencyCode,
    required int openingBalanceMinor,
  }) {
    return _db
        .into(_db.accounts)
        .insert(
          AccountsCompanion.insert(
            name: name,
            type: type,
            currencyCode: Value(currencyCode),
            openingBalanceMinor: Value(openingBalanceMinor),
          ),
        );
  }

  Future<int> deleteAccount(int id) {
    return (_db.delete(_db.accounts)..where((tbl) => tbl.id.equals(id))).go();
  }
}
