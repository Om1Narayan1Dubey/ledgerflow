import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/database/app_database.dart';
import '../../core/utils/money_utils.dart';
import '../accounts/account_providers.dart';
import '../currency/fx_providers.dart';
import '../currency/fx_repository.dart';
import 'transaction_providers.dart';

class AddTransactionSheet extends ConsumerStatefulWidget {
  const AddTransactionSheet({super.key});

  /// Creates the state object that manages the add-transaction form.
  @override
  ConsumerState<AddTransactionSheet> createState() =>
      _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  static const List<String> _expenseCategories = [
    'Food',
    'Travel',
    'Bills',
    'Shopping',
    'Subscriptions',
    'Other',
  ];

  static const List<String> _incomeCategories = [
    'Salary',
    'Freelance',
    'Investment',
    'Gift',
    'Other',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  String _type = 'expense';
  String _selectedCategory = _expenseCategories.first;
  int? _selectedAccountId;
  String? _selectedCurrency;
  DateTime _selectedDate = DateTime.now();

  /// Returns the category list that matches the selected transaction type.
  List<String> get _activeCategories =>
      _type == 'income' ? _incomeCategories : _expenseCategories;

  /// Releases the form controllers when the sheet is removed.
  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  /// Resolves the multiplier converting 1 unit of [currency] into [baseCurrency].
  double? _resolveRateToBase({
    required String currency,
    required String baseCurrency,
    required FxRatesSnapshot? snapshot,
  }) {
    if (currency == baseCurrency) return 1.0;
    return snapshot?.rateToBase(currency);
  }

  /// Opens the date picker and stores the date chosen by the user.
  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, 12, 31),
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  /// Validates the form, locks the FX rate, saves the transaction, and closes the sheet.
  Future<void> _saveTransaction({
    required List<Account> accounts,
    required String selectedCurrency,
    required double? fxRateToBase,
  }) async {
    if (!_formKey.currentState!.validate() ||
        accounts.isEmpty ||
        fxRateToBase == null) {
      return;
    }

    final Account selectedAccount = accounts.firstWhere(
          (Account account) => account.id == _selectedAccountId,
      orElse: () => accounts.first,
    );

    final double parsedAmount = double.parse(_amountController.text.trim());
    final int originalMinor = MoneyUtils.toMinorUnits(parsedAmount);
    final int baseMinor = (originalMinor * fxRateToBase).round();

    await ref.read(transactionRepositoryProvider).addTransaction(
      accountId: selectedAccount.id,
      type: _type,
      category: _selectedCategory,
      note: _noteController.text,
      originalAmountMinor: originalMinor,
      originalCurrency: selectedCurrency,
      fxRateToBase: fxRateToBase,
      baseAmountMinor: baseMinor,
      transactionDate: _selectedDate,
    );

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  /// Shows the active FX rate and live converted base-currency total for foreign entries.
  Widget _buildFxPreviewCard({
    required BuildContext context,
    required String activeCurrency,
    required String baseCurrency,
    required AsyncValue<FxRatesSnapshot> fxRatesAsync,
    required double? rateToBase,
  }) {
    final FxRatesSnapshot? snapshot = fxRatesAsync.value;
    final double? typedAmount = double.tryParse(_amountController.text.trim());

    String statusText;
    if (fxRatesAsync.isLoading && rateToBase == null) {
      statusText = 'Fetching $activeCurrency → $baseCurrency rate...';
    } else if (rateToBase == null) {
      statusText =
      'No cached rate for $activeCurrency yet. Connect online and tap refresh.';
    } else {
      final String sourceTag =
      (snapshot?.isFromCache ?? true) ? 'Cached' : 'Live';
      statusText =
      '1 $activeCurrency = ${rateToBase.toStringAsFixed(2)} $baseCurrency ($sourceTag)';

      if (typedAmount != null && typedAmount > 0) {
        final int convertedMinor =
        (MoneyUtils.toMinorUnits(typedAmount) * rateToBase).round();
        final String formattedBase = MoneyUtils.format(
          convertedMinor,
          currencyCode: baseCurrency,
        );
        statusText = '$statusText\n≈ $formattedBase';
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.currency_exchange, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              statusText,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          IconButton(
            tooltip: 'Refresh FX rates',
            onPressed: fxRatesAsync.isLoading
                ? null
                : () => ref.read(fxRatesProvider.notifier).refreshRates(),
            icon: fxRatesAsync.isLoading
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.refresh, size: 20),
          ),
        ],
      ),
    );
  }

  /// Builds the form used to enter a new income or expense.
  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(accountsStreamProvider);
    final String baseCurrency = ref.watch(baseCurrencyProvider);
    final AsyncValue<FxRatesSnapshot> fxRatesAsync = ref.watch(fxRatesProvider);
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, keyboardInset + 24),
      child: accountsAsync.when(
        loading: () => const SizedBox(
          height: 160,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (Object error, StackTrace stack) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text('Could not load accounts: $error'),
        ),
        data: (List<Account> accounts) {
          if (accounts.isEmpty) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Create an Account First',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Add a bank account, cash wallet, or credit card on the Dashboard before logging transactions.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Got it'),
                ),
              ],
            );
          }

          final int activeAccountId =
          accounts.any((Account a) => a.id == _selectedAccountId)
              ? _selectedAccountId!
              : accounts.first.id;

          final Account activeAccount = accounts.firstWhere(
                (Account a) => a.id == activeAccountId,
          );
          final String activeCurrency =
              _selectedCurrency ?? activeAccount.currencyCode;
          final List<String> currencyOptions = <String>{
            ...FxRepository.defaultSupportedCurrencies,
            activeCurrency,
          }.toList();
          final double? rateToBase = _resolveRateToBase(
            currency: activeCurrency,
            baseCurrency: baseCurrency,
            snapshot: fxRatesAsync.value,
          );

          return Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Add Transaction',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),

                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment<String>(
                        value: 'expense',
                        label: Text('Expense'),
                        icon: Icon(Icons.arrow_upward),
                      ),
                      ButtonSegment<String>(
                        value: 'income',
                        label: Text('Income'),
                        icon: Icon(Icons.arrow_downward),
                      ),
                    ],
                    selected: <String>{_type},
                    onSelectionChanged: (Set<String> selection) {
                      final String nextType = selection.first;
                      setState(() {
                        _type = nextType;
                        _selectedCategory = _activeCategories.first;
                      });
                    },
                  ),
                  const SizedBox(height: 16),

                  DropdownButtonFormField<int>(
                    initialValue: activeAccountId,
                    decoration: const InputDecoration(
                      labelText: 'Account',
                      border: OutlineInputBorder(),
                    ),
                    items: accounts
                        .map(
                          (Account account) => DropdownMenuItem<int>(
                        value: account.id,
                        child: Text(
                          '${account.name} (${account.currencyCode})',
                        ),
                      ),
                    )
                        .toList(),
                    onChanged: (int? newId) {
                      if (newId != null) {
                        final Account picked = accounts.firstWhere(
                              (Account a) => a.id == newId,
                        );
                        setState(() {
                          _selectedAccountId = newId;
                          _selectedCurrency = picked.currencyCode;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Amount',
                            hintText: '0.00',
                            border: OutlineInputBorder(),
                          ),
                          validator: (String? value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter an amount';
                            }
                            final double? parsed =
                            double.tryParse(value.trim());
                            if (parsed == null || parsed <= 0) {
                              return 'Enter a valid amount greater than 0';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          key: ValueKey<String>(activeCurrency),
                          initialValue: activeCurrency,
                          decoration: const InputDecoration(
                            labelText: 'Currency',
                            border: OutlineInputBorder(),
                          ),
                          items: currencyOptions
                              .map(
                                (String code) => DropdownMenuItem<String>(
                              value: code,
                              child: Text(code),
                            ),
                          )
                              .toList(),
                          onChanged: (String? newCurrency) {
                            if (newCurrency != null) {
                              setState(() => _selectedCurrency = newCurrency);
                            }
                          },
                        ),
                      ),
                    ],
                  ),

                  if (activeCurrency != baseCurrency) ...[
                    const SizedBox(height: 10),
                    _buildFxPreviewCard(
                      context: context,
                      activeCurrency: activeCurrency,
                      baseCurrency: baseCurrency,
                      fxRatesAsync: fxRatesAsync,
                      rateToBase: rateToBase,
                    ),
                  ],
                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    key: ValueKey<String>(_type),
                    initialValue: _selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(),
                    ),
                    items: _activeCategories
                        .map(
                          (String category) => DropdownMenuItem<String>(
                        value: category,
                        child: Text(category),
                      ),
                    )
                        .toList(),
                    onChanged: (String? newCategory) {
                      if (newCategory != null) {
                        setState(() => _selectedCategory = newCategory);
                      }
                    },
                  ),
                  const SizedBox(height: 12),

                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Date: ${DateFormat.yMMMd().format(_selectedDate)}',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      labelText: 'Note (Optional)',
                      hintText: 'e.g., Lunch, Metro pass, Client payment',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  FilledButton(
                    onPressed: rateToBase == null
                        ? null
                        : () => _saveTransaction(
                      accounts: accounts,
                      selectedCurrency: activeCurrency,
                      fxRateToBase: rateToBase,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Text('Save Transaction'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}