import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../transactions/transaction_providers.dart';

// Represents one spending category's total and share of the active month's expenses
class CategorySpend {
  const CategorySpend({
    required this.category,
    required this.amountMinor,
    required this.shareRatio,
  });

  final String category;

  final int amountMinor;

  final double shareRatio;
}

// Represents one calendar month's Income vs. Expense bar for the 6-month trend chart
class MonthlyCashflowPoint {
  const MonthlyCashflowPoint({
    required this.month,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final DateTime month;

  final int incomeMinor;

  final int expenseMinor;

  int get netMinor => incomeMinor - expenseMinor;
}

// Complete, chart-ready financial summary handed to AnalyticsScreen for one selected month
class MonthlyAnalyticsSnapshot {
  const MonthlyAnalyticsSnapshot({
    required this.month,
    required this.totalIncomeMinor,
    required this.totalExpenseMinor,
    required this.netCashflowMinor,
    required this.savingsRatePercent,
    required this.transactionCount,
    required this.categoryBreakdown,
    required this.sixMonthTrend,
  });

  final DateTime month;

  final int totalIncomeMinor;

  final int totalExpenseMinor;

  final int netCashflowMinor;

  final double? savingsRatePercent;

  final int transactionCount;

  final List<CategorySpend> categoryBreakdown;

  final List<MonthlyCashflowPoint> sixMonthTrend;
}

// Holds the calendar month currently being inspected on the Analytics tab
class AnalyticsMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  void previousMonth() {
    state = DateTime(state.year, state.month - 1);
  }

  void nextMonth() {
    state = DateTime(state.year, state.month + 1);
  }
}

// Exposes Analytics' independent month selector so it never interferes with the Budgets tab
final selectedAnalyticsMonthProvider =
    NotifierProvider<AnalyticsMonthNotifier, DateTime>(
      AnalyticsMonthNotifier.new,
    );

int _monthKey(int year, int month) => (year * 12) + month;

// Derived provider computing monthly KPIs, category breakdown, and 6-month trend in one pass
final monthlyAnalyticsProvider = Provider<MonthlyAnalyticsSnapshot>((ref) {
  final DateTime activeMonth = ref.watch(selectedAnalyticsMonthProvider);
  final List<Transaction> transactions =
      ref.watch(transactionsStreamProvider).value ?? const <Transaction>[];

  // Build the 6 chronological calendar months ending on activeMonth (oldest -> newest)
  final List<DateTime> trendMonths = List<DateTime>.generate(
    6,
    (int index) => DateTime(activeMonth.year, activeMonth.month - (5 - index)),
  );

  // Compute integer range keys for fast O(1) window checks inside the transaction loop
  final int firstKey = _monthKey(
    trendMonths.first.year,
    trendMonths.first.month,
  );
  final int activeKey = _monthKey(activeMonth.year, activeMonth.month);

  // Running buckets for the 6-month trend and the active month's spending categories
  final Map<int, int> incomeByMonth = <int, int>{};
  final Map<int, int> expenseByMonth = <int, int>{};
  final Map<String, int> categoryTotals = <String, int>{};
  final Map<String, String> categoryDisplayNames = <String, String>{};
  int activeMonthTxCount = 0;

  // Single pass over the transaction ledger populates both the 6-month trend and category breakdown
  for (final Transaction tx in transactions) {
    final int txKey = _monthKey(
      tx.transactionDate.year,
      tx.transactionDate.month,
    );

    if (txKey < firstKey || txKey > activeKey) continue;

    if (tx.type == 'income') {
      incomeByMonth[txKey] = (incomeByMonth[txKey] ?? 0) + tx.baseAmountMinor;
    } else {
      expenseByMonth[txKey] = (expenseByMonth[txKey] ?? 0) + tx.baseAmountMinor;
    }

    if (txKey == activeKey) {
      activeMonthTxCount++;

      if (tx.type != 'income') {
        final String trimmedName = tx.category.trim();
        final String normalizedKey = trimmedName.toLowerCase();

        categoryDisplayNames.putIfAbsent(normalizedKey, () => trimmedName);
        categoryTotals[normalizedKey] =
            (categoryTotals[normalizedKey] ?? 0) + tx.baseAmountMinor;
      }
    }
  }

  // Pull the active month's headline KPI numbers from our buckets
  final int totalIncomeMinor = incomeByMonth[activeKey] ?? 0;
  final int totalExpenseMinor = expenseByMonth[activeKey] ?? 0;
  final int netCashflowMinor = totalIncomeMinor - totalExpenseMinor;

  // Calculate Savings Rate = (Net / Income) * 100; leave null if income is 0 to avoid NaN/Infinity
  final double? savingsRatePercent = totalIncomeMinor > 0
      ? (netCashflowMinor / totalIncomeMinor) * 100
      : null;

  // Convert category buckets into sorted CategorySpend items (biggest spending category first)
  final List<CategorySpend> categoryBreakdown =
      categoryTotals.entries
          .map(
            (MapEntry<String, int> entry) => CategorySpend(
              category: categoryDisplayNames[entry.key] ?? entry.key,
              amountMinor: entry.value,

              shareRatio: totalExpenseMinor > 0
                  ? entry.value / totalExpenseMinor
                  : 0.0,
            ),
          )
          .toList()
        ..sort(
          (CategorySpend a, CategorySpend b) =>
              b.amountMinor.compareTo(a.amountMinor),
        );

  // Build all 6 monthly points (empty months safely get 0 instead of disappearing from the chart)
  final List<MonthlyCashflowPoint> sixMonthTrend = trendMonths.map((
    DateTime m,
  ) {
    final int key = _monthKey(m.year, m.month);
    return MonthlyCashflowPoint(
      month: m,
      incomeMinor: incomeByMonth[key] ?? 0,
      expenseMinor: expenseByMonth[key] ?? 0,
    );
  }).toList();

  return MonthlyAnalyticsSnapshot(
    month: activeMonth,
    totalIncomeMinor: totalIncomeMinor,
    totalExpenseMinor: totalExpenseMinor,
    netCashflowMinor: netCashflowMinor,
    savingsRatePercent: savingsRatePercent,
    transactionCount: activeMonthTxCount,
    categoryBreakdown: categoryBreakdown,
    sixMonthTrend: sixMonthTrend,
  );
});
