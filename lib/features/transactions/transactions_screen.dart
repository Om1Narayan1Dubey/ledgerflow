import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/database/app_database.dart';
import '../../core/utils/money_utils.dart';
import '../accounts/account_providers.dart';
import 'add_transaction_sheet.dart';
import 'transaction_providers.dart';
import '../currency/fx_providers.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  /// Opens the form for creating a new transaction.
  void _openAddTransactionSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,

      isScrollControlled: true,
      builder: (BuildContext sheetContext) => const AddTransactionSheet(),
    );
  }

  /// Deletes a transaction and offers an undo action in a snackbar.
  Future<void> _deleteWithUndo(
    BuildContext context,
    WidgetRef ref,
    Transaction tx,
  ) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(transactionRepositoryProvider);

    await repository.deleteTransaction(tx.id);

    messenger.clearSnackBars();

    messenger.showSnackBar(
      SnackBar(
        content: Text('Deleted ${tx.category}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            repository.restoreTransaction(tx);
          },
        ),
      ),
    );
  }

  /// Builds the transaction ledger and its empty state.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Transaction>> transactionsAsync = ref.watch(
      transactionsStreamProvider,
    );

    final List<Account> accounts =
        ref.watch(accountsStreamProvider).value ?? const <Account>[];
    final String baseCurrency = ref.watch(baseCurrencyProvider);

    final accountNames = <int, String>{
      for (final Account account in accounts) account.id: account.name,
    };

    return Scaffold(
      body: transactionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),

        error: (Object error, StackTrace stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Could not load transactions: $error'),
          ),
        ),

        data: (List<Transaction> transactions) {
          if (transactions.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 56,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No transactions yet',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Log your first income or expense to see your ledger and wallet balances update live.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => _openAddTransactionSheet(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Add First Transaction'),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: transactions.length,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(height: 10),
            itemBuilder: (BuildContext context, int index) {
              final Transaction tx = transactions[index];
              final bool isIncome = tx.type == 'income';

              final Color amountColor = isIncome
                  ? const Color(0xFF16A34A)
                  : Theme.of(context).colorScheme.error;

              final String formattedAmount = MoneyUtils.format(
                tx.originalAmountMinor,
                currencyCode: tx.originalCurrency,
              );
              final String signedAmount =
                  '${isIncome ? '+' : '-'}$formattedAmount';

              final String walletName = accountNames[tx.accountId] ?? 'Account';
              final String dateLabel = DateFormat.yMMMd().format(
                tx.transactionDate,
              );
              final String subtitleText = tx.note == null
                  ? '$walletName • $dateLabel'
                  : '$walletName • $dateLabel\n${tx.note}';

              return Dismissible(
                key: ValueKey<int>(tx.id),

                direction: DismissDirection.endToStart,

                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.error,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.delete_outline, color: Colors.white),
                ),

                onDismissed: (DismissDirection direction) {
                  _deleteWithUndo(context, ref, tx);
                },
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: amountColor.withValues(alpha: 0.14),
                      child: Icon(
                        isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                        color: amountColor,
                      ),
                    ),

                    title: Text(
                      tx.category,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),

                    subtitle: Text(subtitleText),

                    isThreeLine: tx.note != null,

                    trailing: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          signedAmount,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: amountColor,
                          ),
                        ),
                        if (tx.originalCurrency != baseCurrency)
                          Text(
                            '≈ ${MoneyUtils.format(tx.baseAmountMinor, currencyCode: baseCurrency)}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddTransactionSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Transaction'),
      ),
    );
  }
}
