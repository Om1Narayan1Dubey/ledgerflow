import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../transactions/transaction_providers.dart';
import 'budget_repository.dart';

enum BudgetStatus { onTrack, nearLimit, overBudget }

class BudgetProgress {
  const BudgetProgress({
    required this.budget,
    required this.spentMinor,
    required this.remainingMinor,
    required this.utilizationRatio,
    required this.projectedMonthEndMinor,
    required this.isBurningFast,
    required this.status,
  });

  final Budget budget;

  final int spentMinor;

  final int remainingMinor;

  final double utilizationRatio;

  final int projectedMonthEndMinor;

  final bool isBurningFast;

  final BudgetStatus status;
}

// Exposes a single BudgetRepository wired to LedgerFlow's shared SQLite database
final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  final AppDatabase database = ref.watch(databaseProvider);
  return BudgetRepository(database);
});

// Holds the currently viewed calendar month (always normalized to day 1 at midnight)
class BudgetMonthNotifier extends Notifier<DateTime> {
  // Defaults to the current calendar month when the app opens
  @override
  DateTime build() {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  // Moves one month backward (Dart automatically rolls Jan -> previous year's Dec)
  void previousMonth() {
    state = DateTime(state.year, state.month - 1);
  }

  // Moves one month forward (Dart automatically rolls Dec -> next year's Jan)
  void nextMonth() {
    state = DateTime(state.year, state.month + 1);
  }
}

// Exposes the active budget month so users can browse past, current, or future budgets
final selectedBudgetMonthProvider =
    NotifierProvider<BudgetMonthNotifier, DateTime>(BudgetMonthNotifier.new);

// Streams every saved Budget row for whichever month is currently selected
final budgetsStreamProvider = StreamProvider<List<Budget>>((ref) {
  final DateTime activeMonth = ref.watch(selectedBudgetMonthProvider);
  final BudgetRepository repository = ref.watch(budgetRepositoryProvider);

  return repository.watchBudgetsForMonth(
    year: activeMonth.year,
    month: activeMonth.month,
  );
});

// Derived provider combining saved monthly budgets with live expenses and burn-rate alerts
final budgetProgressListProvider = Provider((ref) {
  final DateTime activeMonth = ref.watch(selectedBudgetMonthProvider);
  final List<Budget> budgets =
      ref.watch(budgetsStreamProvider).value ?? const <Budget>[];
  final List<Transaction> transactions =
      ref.watch(transactionsStreamProvider).value ?? const <Transaction>[];

  // Step 1: Sum all expenses for the selected month grouped by normalized category name
  final Map<String, int> spentByCategory = <String, int>{};
  for (final Transaction tx in transactions) {
    // Only expenses count against a spending budget; ignore income rows
    if (tx.type != 'expense') continue;
    // Only include transactions whose date falls inside the active year and month
    if (tx.transactionDate.year != activeMonth.year ||
        tx.transactionDate.month != activeMonth.month) {
      continue;
    }

    // Lowercase key avoids mismatches if casing ever varies (e.g., 'Food' vs 'food')
    final String categoryKey = tx.category.trim().toLowerCase();
    // Sum baseAmountMinor so foreign-currency expenses count accurately in base currency
    spentByCategory[categoryKey] =
        (spentByCategory[categoryKey] ?? 0) + tx.baseAmountMinor;
  }

  // Step 2: Determine calendar length using day 0 of the next month (pure Dart, handles leap years)
  final int daysInMonth = DateTime(
    activeMonth.year,
    activeMonth.month + 1,
    0,
  ).day;
  final DateTime now = DateTime.now();
  final bool isCurrentMonth =
      activeMonth.year == now.year && activeMonth.month == now.month;
  // Use today's day-of-month for active projections (always >= 1, so division is always safe)
  final int daysElapsed = isCurrentMonth ? now.day : daysInMonth;

  // Step 3: Build a BudgetProgress report card for each saved category budget
  return budgets.map((Budget budget) {
    final String categoryKey = budget.category.trim().toLowerCase();
    final int spentMinor = spentByCategory[categoryKey] ?? 0;
    final int remainingMinor = budget.limitMinor - spentMinor;

    // Guard against division by zero if a limit is ever 0
    final double utilizationRatio = budget.limitMinor > 0
        ? spentMinor / budget.limitMinor
        : 0.0;

    // Forecast end-of-month spend only while the month is still in progress
    final int projectedMonthEndMinor = isCurrentMonth
        ? ((spentMinor / daysElapsed) * daysInMonth).round()
        : spentMinor;

    // Flag high burn rate if current daily pace is projected to cross the monthly cap
    final bool isBurningFast =
        isCurrentMonth &&
        budget.limitMinor > 0 &&
        spentMinor > 0 &&
        projectedMonthEndMinor > budget.limitMinor;

    // Assign the final alert tier: Over Budget -> Near Limit / Burning Fast -> On Track
    final BudgetStatus status;
    if (budget.limitMinor > 0 && spentMinor > budget.limitMinor) {
      status = BudgetStatus.overBudget;
    } else if (utilizationRatio >= 0.80 || isBurningFast) {
      status = BudgetStatus.nearLimit;
    } else {
      status = BudgetStatus.onTrack;
    }

    return BudgetProgress(
      budget: budget,
      spentMinor: spentMinor,
      remainingMinor: remainingMinor,
      utilizationRatio: utilizationRatio,
      projectedMonthEndMinor: projectedMonthEndMinor,
      isBurningFast: isBurningFast,
      status: status,
    );
  }).toList();
});
