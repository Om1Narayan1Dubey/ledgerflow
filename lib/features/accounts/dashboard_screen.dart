import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/database/app_database.dart';
import '../transactions/transaction_providers.dart';
import '../../core/utils/money_utils.dart';
import 'account_providers.dart';
import 'add_account_sheet.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  /// Opens the form for creating a new account.
  void _openAddAccountSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => const AddAccountSheet(),
    );
  }

  /// Chooses an icon that matches the account type.
  IconData _iconForType(String type) {
    return switch (type) {
      'cash' => Icons.payments_outlined,
      'credit_card' => Icons.credit_card_outlined,
      _ => Icons.account_balance_outlined,
    };
  }

  /// Converts the stored account type into a readable label.
  String _labelForType(String type) {
    return switch (type) {
      'cash' => 'Cash Wallet',
      'credit_card' => 'Credit Card',
      _ => 'Bank Account',
    };
  }

  /// Builds the dashboard with the account list and balances.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Account>> accountsAsync = ref.watch(
      accountsStreamProvider,
    );
    final liveBalances = ref.watch(accountBalancesProvider);

    return Scaffold(
      body: accountsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),

        error: (Object error, StackTrace stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Could not load accounts: $error'),
          ),
        ),

        data: (List<Account> accounts) {
          if (accounts.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 56,
                      color: Theme.of(context).colorScheme.primary,
                    ),

                    const SizedBox(height: 16),

                    Text(
                      'No accounts yet',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),

                    const SizedBox(height: 8),
                    const Text(
                      'Add a bank account, cash wallet, or credit card to start tracking your cashflow.',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => _openAddAccountSheet(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Add First Account'),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: accounts.length,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(height: 12),

            itemBuilder: (BuildContext context, int index) {
              final Account account = accounts[index];

              final int liveBalanceMinor =
                  liveBalances[account.id] ?? account.openingBalanceMinor;
              final String formattedBalance = MoneyUtils.format(
                liveBalanceMinor,
                currencyCode: account.currencyCode,
              );

              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Icon(_iconForType(account.type)),
                  ),

                  title: Text(
                    account.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),

                  subtitle: Text(
                    '${_labelForType(account.type)} • ${account.currencyCode}',
                  ),

                  trailing: Text(
                    formattedBalance,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddAccountSheet(context),

        icon: const Icon(Icons.add),
        label: const Text('Add Account'),
      ),
    );
  }
}
