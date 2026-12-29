import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/database/app_database.dart';
import '../../core/utils/money_utils.dart';
import '../currency/fx_providers.dart';
import 'budget_providers.dart';

// Slide-up bottom sheet for creating a new monthly budget or updating an existing one
class AddBudgetSheet extends ConsumerStatefulWidget {
  const AddBudgetSheet({super.key, this.existingBudget});

  final Budget? existingBudget;

  @override
  ConsumerState<AddBudgetSheet> createState() => _AddBudgetSheetState();
}

// Holds temporary form state until the user taps "Save Budget" / "Update Budget"
class _AddBudgetSheetState extends ConsumerState<AddBudgetSheet> {
  static const List<String> _budgetCategories = [
    'Food',
    'Travel',
    'Bills',
    'Shopping',
    'Subscriptions',
    'Other',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _limitController = TextEditingController();

  String _selectedCategory = _budgetCategories.first;

  @override
  void initState() {
    super.initState();
    final Budget? existing = widget.existingBudget;
    if (existing != null) {
      _selectedCategory = existing.category;

      _limitController.text = (existing.limitMinor / 100).toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  // Validates input, converts limit to integer minor units, and upserts the row in SQLite
  Future<void> _saveBudget(DateTime activeMonth) async {
    if (!_formKey.currentState!.validate()) return;

    final double parsedLimit = double.parse(_limitController.text.trim());
    final int limitMinor = MoneyUtils.toMinorUnits(parsedLimit);

    await ref
        .read(budgetRepositoryProvider)
        .upsertBudget(
          category: _selectedCategory,
          limitMinor: limitMinor,
          month: activeMonth.month,
          year: activeMonth.year,
        );

    if (!mounted) return;

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final DateTime activeMonth = ref.watch(selectedBudgetMonthProvider);
    final String baseCurrency = ref.watch(baseCurrencyProvider);

    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    final bool isEditing = widget.existingBudget != null;
    final String monthLabel = DateFormat.yMMMM().format(activeMonth);

    final List<String> categoryOptions = <String>{
      ..._budgetCategories,
      _selectedCategory,
    }.toList();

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
                isEditing ? 'Update Budget' : 'Set Monthly Budget',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),

              Text(
                'Applies to $monthLabel',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Expense Category',
                  border: OutlineInputBorder(),
                ),
                items: categoryOptions
                    .map(
                      (String category) => DropdownMenuItem<String>(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: isEditing
                    ? null
                    : (String? newCategory) {
                        if (newCategory != null) {
                          setState(() => _selectedCategory = newCategory);
                        }
                      },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _limitController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Monthly Limit ($baseCurrency)',
                  hintText: '5000.00',
                  border: const OutlineInputBorder(),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a monthly limit';
                  }
                  final double? parsed = double.tryParse(value.trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Enter a valid limit greater than 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              FilledButton(
                onPressed: () => _saveBudget(activeMonth),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(isEditing ? 'Update Budget' : 'Save Budget'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
