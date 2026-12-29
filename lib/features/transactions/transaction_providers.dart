import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';

import '../../core/database/database_provider.dart';

import '../accounts/account_providers.dart';

import 'transaction_repository.dart';

/// Creates the transaction repository using the shared database.
final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final AppDatabase database = ref.watch(databaseProvider);

  return TransactionRepository(database);
});

/// Streams all transactions so the ledger refreshes when data changes.
final transactionsStreamProvider = StreamProvider<List<Transaction>>((ref) {
  final TransactionRepository repository = ref.watch(
    transactionRepositoryProvider,
  );

  return repository.watchAllTransactions();
});

/// Calculates each account balance from its opening amount and transactions.
final accountBalancesProvider = Provider((ref) {
      final List<Account> accounts =
          ref.watch(accountsStreamProvider).value ?? const <Account>[];

      final List<Transaction> transactions =
          ref.watch(transactionsStreamProvider).value ?? const <Transaction>[];

      final Map<int, int> balances = <int, int>{
        for (final Account account in accounts)
          account.id: account.openingBalanceMinor,
      };

      final Map<int, String> accountCurrencies = <int, String>{
        for (final Account account in accounts)
          account.id: account.currencyCode,
      };

      for (final Transaction tx in transactions) {
        final int? currentBalance = balances[tx.accountId];
        if (currentBalance == null) continue;

        final int deltaMinor =
            tx.originalCurrency == accountCurrencies[tx.accountId]
            ? tx.originalAmountMinor
            : tx.baseAmountMinor;

        balances[tx.accountId] = tx.type == 'income'
            ? currentBalance + deltaMinor
            : currentBalance - deltaMinor;
      }

      return balances;
    });
