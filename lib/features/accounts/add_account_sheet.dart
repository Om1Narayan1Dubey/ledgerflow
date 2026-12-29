import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/utils/money_utils.dart';
import 'account_providers.dart';

class AddAccountSheet extends ConsumerStatefulWidget {
  const AddAccountSheet({super.key});

  /// Creates the state object that manages the add-account form.
  @override
  ConsumerState<AddAccountSheet> createState() => _AddAccountSheetState();
}

class _AddAccountSheetState extends ConsumerState<AddAccountSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();

  final TextEditingController _balanceController = TextEditingController();

  String _selectedType = 'bank';

  String _selectedCurrency = 'INR';

  /// Releases the form controllers when the sheet is removed.
  @override
  void dispose() {
    _nameController.dispose();

    _balanceController.dispose();

    super.dispose();
  }

  /// Validates the form, saves the account, and closes the sheet.
  Future<void> _saveAccount() async {
    if (!_formKey.currentState!.validate()) return;

    final double parsedBalance =
        double.tryParse(_balanceController.text.trim()) ?? 0.0;

    final int openingBalanceMinor = MoneyUtils.toMinorUnits(parsedBalance);

    await ref
        .read(accountRepositoryProvider)
        .addAccount(
          name: _nameController.text.trim(),

          type: _selectedType,

          currencyCode: _selectedCurrency,

          openingBalanceMinor: openingBalanceMinor,
        );

    if (!mounted) return;

    Navigator.of(context).pop();
  }

  /// Builds the form used to enter a new account.
  @override
  Widget build(BuildContext context) {
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, keyboardInset + 24),

      child: Form(
        key: _formKey,

        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,

            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add Account',
                style: Theme.of(context).textTheme.titleLarge,
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _nameController,

                decoration: const InputDecoration(
                  labelText: 'Account Name',
                  hintText: 'e.g., HDFC Savings, Cash Wallet',
                  border: OutlineInputBorder(),
                ),

                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter an account name';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                initialValue: _selectedType,

                decoration: const InputDecoration(
                  labelText: 'Account Type',
                  border: OutlineInputBorder(),
                ),

                items: const [
                  DropdownMenuItem(value: 'bank', child: Text('Bank Account')),
                  DropdownMenuItem(value: 'cash', child: Text('Cash')),
                  DropdownMenuItem(
                    value: 'credit_card',
                    child: Text('Credit Card'),
                  ),
                ],

                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() => _selectedType = newValue);
                  }
                },
              ),

              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                initialValue: _selectedCurrency,

                decoration: const InputDecoration(
                  labelText: 'Currency',
                  border: OutlineInputBorder(),
                ),

                items: const [
                  DropdownMenuItem(value: 'INR', child: Text('INR (₹)')),
                  DropdownMenuItem(value: 'USD', child: Text('USD (\$)')),
                  DropdownMenuItem(value: 'EUR', child: Text('EUR (€)')),
                  DropdownMenuItem(value: 'GBP', child: Text('GBP (£)')),
                ],

                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() => _selectedCurrency = newValue);
                  }
                },
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _balanceController,

                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),

                decoration: const InputDecoration(
                  labelText: 'Opening Balance',
                  hintText: '0.00',
                  border: OutlineInputBorder(),
                ),

                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) return null;
                  final double? parsed = double.tryParse(value.trim());
                  if (parsed == null || parsed < 0) {
                    return 'Enter a valid non-negative amount';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              FilledButton(
                onPressed: _saveAccount,

                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text('Save Account'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
