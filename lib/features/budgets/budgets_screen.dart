import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/database/app_database.dart';
import '../../core/utils/money_utils.dart';
import '../currency/fx_providers.dart';
import 'add_budget_sheet.dart';
import 'budget_providers.dart';

// Main Budgets tab displaying monthly category caps, progress bars, and burn-rate alerts
class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  void _openBudgetSheet(BuildContext context, {Budget? existingBudget}) {
    showModalBottomSheet<void>(
      context: context,

      isScrollControlled: true,
      builder: (BuildContext sheetContext) =>
          AddBudgetSheet(existingBudget: existingBudget),
    );
  }

  // Deletes a swiped budget row and offers an instant Undo snackbar
  Future<void> _deleteWithUndo(
    BuildContext context,
    WidgetRef ref,
    Budget budget,
  ) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(budgetRepositoryProvider);

    await repository.deleteBudget(budget.id);

    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Deleted ${budget.category} budget'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            repository.restoreBudget(budget);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime activeMonth = ref.watch(selectedBudgetMonthProvider);
    final AsyncValue<List<Budget>> budgetsAsync = ref.watch(
      budgetsStreamProvider,
    );
    final List<BudgetProgress> progressList = ref.watch(
      budgetProgressListProvider,
    );
    final String baseCurrency = ref.watch(baseCurrencyProvider);

    final String monthLabel = DateFormat.yMMMM().format(activeMonth);

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: () => ref
                      .read(selectedBudgetMonthProvider.notifier)
                      .previousMonth(),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  monthLabel,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: () => ref
                      .read(selectedBudgetMonthProvider.notifier)
                      .nextMonth(),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),

          Expanded(
            child: budgetsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (Object error, StackTrace stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Could not load budgets: $error'),
                ),
              ),
              data: (List<Budget> _) {
                if (progressList.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.pie_chart_outline,
                            size: 56,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No budgets for $monthLabel',
                            style: Theme.of(context).textTheme.titleLarge,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Set monthly category limits to track spending progress and get early burn-rate alerts.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: () => _openBudgetSheet(context),
                            icon: const Icon(Icons.add),
                            label: const Text('Set First Budget'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: progressList.length,
                  separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (BuildContext context, int index) {
                    final BudgetProgress progress = progressList[index];
                    final Budget budget = progress.budget;

                    return Dismissible(
                      key: ValueKey<int>(budget.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.error,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.delete_outline,
                          color: Colors.white,
                        ),
                      ),
                      onDismissed: (_) => _deleteWithUndo(context, ref, budget),
                      child: _BudgetCard(
                        progress: progress,
                        baseCurrency: baseCurrency,
                        onTap: () =>
                            _openBudgetSheet(context, existingBudget: budget),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openBudgetSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Set Budget'),
      ),
    );
  }
}

// Self-contained card widget displaying one category's bar, amounts, and burn-rate badge
class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.progress,
    required this.baseCurrency,
    required this.onTap,
  });

  final BudgetProgress progress;
  final String baseCurrency;
  final VoidCallback onTap;

  Color _statusColor(BuildContext context) {
    switch (progress.status) {
      case BudgetStatus.onTrack:
        return const Color(0xFF16A34A);
      case BudgetStatus.nearLimit:
        return const Color(0xFFD97706);
      case BudgetStatus.overBudget:
        return Theme.of(context).colorScheme.error;
    }
  }

  // Chooses a concise badge label explaining why the card is in its current alert state
  String _statusLabel() {
    switch (progress.status) {
      case BudgetStatus.onTrack:
        return 'On Track';
      case BudgetStatus.nearLimit:
        return progress.isBurningFast ? 'Burning Fast' : 'Near Limit';
      case BudgetStatus.overBudget:
        return 'Over Budget';
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color statusColor = _statusColor(context);
    final String spentText = MoneyUtils.format(
      progress.spentMinor,
      currencyCode: baseCurrency,
    );
    final String limitText = MoneyUtils.format(
      progress.budget.limitMinor,
      currencyCode: baseCurrency,
    );
    final bool isOver = progress.remainingMinor < 0;
    final String remainingText = isOver
        ? 'Over by ${MoneyUtils.format(progress.remainingMinor.abs(), currencyCode: baseCurrency)}'
        : '${MoneyUtils.format(progress.remainingMinor, currencyCode: baseCurrency)} left';

    final int percentUsed = (progress.utilizationRatio * 100).round();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    progress.budget.category,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_statusLabel()} • $percentUsed%',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress.utilizationRatio.clamp(0.0, 1.0),
                  minHeight: 8,
                  color: statusColor,
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 10),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$spentText of $limitText',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    remainingText,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isOver
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),

              if (progress.isBurningFast) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.local_fire_department_outlined,
                      size: 16,
                      color: statusColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'At this pace: ~${MoneyUtils.format(progress.projectedMonthEndMinor, currencyCode: baseCurrency)} by month-end',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
