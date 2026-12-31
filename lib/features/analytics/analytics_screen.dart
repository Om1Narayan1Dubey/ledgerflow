import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/database/app_database.dart';
import '../../core/utils/money_utils.dart';
import '../currency/fx_providers.dart';
import '../transactions/transaction_providers.dart';
import 'analytics_charts.dart';
import 'analytics_providers.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import '../accounts/account_providers.dart';
import 'monthly_statement_pdf.dart';

// Main Analytics tab displaying monthly KPIs, category spending donut, and 6-month trend
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  // Collects the active month's transactions and hands the generated PDF to Android
  Future<void> _exportPdf({
    required BuildContext context,
    required WidgetRef ref,
    required MonthlyAnalyticsSnapshot snapshot,
    required String baseCurrency,
    required bool shareDirectly,
  }) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    final List<Transaction> allTransactions =
        ref.read(transactionsStreamProvider).value ?? const <Transaction>[];
    final List<Account> accounts =
        ref.read(accountsStreamProvider).value ?? const <Account>[];

    final List<Transaction> monthTransactions = allTransactions
        .where(
          (Transaction tx) =>
              tx.transactionDate.year == snapshot.month.year &&
              tx.transactionDate.month == snapshot.month.month,
        )
        .toList();

    final Map<int, String> accountNames = <int, String>{
      for (final Account account in accounts) account.id: account.name,
    };

    final String filename = MonthlyStatementPdf.buildFilename(snapshot.month);

    try {
      if (shareDirectly) {
        final pdfBytes = await MonthlyStatementPdf.build(
          snapshot: snapshot,
          monthTransactions: monthTransactions,
          accountNames: accountNames,
          baseCurrency: baseCurrency,
        );
        await Printing.sharePdf(bytes: pdfBytes, filename: filename);
      } else {
        await Printing.layoutPdf(
          name: filename,
          onLayout: (PdfPageFormat format) => MonthlyStatementPdf.build(
            snapshot: snapshot,
            monthTransactions: monthTransactions,
            accountNames: accountNames,
            baseCurrency: baseCurrency,
            pageFormat: format,
          ),
        );
      }
    } catch (error) {
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(content: Text('Could not export PDF: $error')),
      );
    }
  }

  // Opens a compact 2-option bottom sheet for sharing or previewing/saving the PDF
  void _openExportOptions(
    BuildContext context,
    WidgetRef ref,
    MonthlyAnalyticsSnapshot snapshot,
    String baseCurrency,
  ) {
    final String monthLabel = DateFormat.yMMMM().format(snapshot.month);

    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.share_outlined),
                  title: const Text('Share PDF Statement'),
                  subtitle: Text(
                    'Send $monthLabel via WhatsApp, Gmail, or Drive',
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _exportPdf(
                      context: context,
                      ref: ref,
                      snapshot: snapshot,
                      baseCurrency: baseCurrency,
                      shareDirectly: true,
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.picture_as_pdf_outlined),
                  title: const Text('Preview & Save as PDF'),
                  subtitle: Text(
                    'Inspect $monthLabel pages, print, or save locally',
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _exportPdf(
                      context: context,
                      ref: ref,
                      snapshot: snapshot,
                      baseCurrency: baseCurrency,
                      shareDirectly: false,
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime activeMonth = ref.watch(selectedAnalyticsMonthProvider);
    final AsyncValue<List<Transaction>> transactionsAsync = ref.watch(
      transactionsStreamProvider,
    );
    final MonthlyAnalyticsSnapshot snapshot = ref.watch(
      monthlyAnalyticsProvider,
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
                      .read(selectedAnalyticsMonthProvider.notifier)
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
                      .read(selectedAnalyticsMonthProvider.notifier)
                      .nextMonth(),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),

          Expanded(
            child: transactionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (Object error, StackTrace stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Could not load analytics: $error'),
                ),
              ),
              data: (List<Transaction> _) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  children: [
                    _CashflowSummaryCard(
                      snapshot: snapshot,
                      baseCurrency: baseCurrency,
                    ),
                    const SizedBox(height: 16),

                    _AnalyticsSectionCard(
                      title: 'Spending Breakdown',
                      subtitle: 'Top expense categories for $monthLabel',
                      child: CategoryDonutChart(
                        breakdown: snapshot.categoryBreakdown,
                        totalExpenseMinor: snapshot.totalExpenseMinor,
                        baseCurrency: baseCurrency,
                      ),
                    ),
                    const SizedBox(height: 16),

                    _AnalyticsSectionCard(
                      title: '6-Month Cashflow Trend',
                      subtitle: 'Income vs. expenses ending in $monthLabel',
                      child: CashflowTrendChart(
                        trend: snapshot.sixMonthTrend,
                        baseCurrency: baseCurrency,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openExportOptions(
          context,
          ref,
          snapshot,
          baseCurrency,
        ),
        icon: const Icon(Icons.picture_as_pdf_outlined),
        label: const Text('Export PDF'),
      ),
    );
  }
}

// Top KPI card summarizing Net Cashflow, Savings Rate, Income, and Expenses
class _CashflowSummaryCard extends StatelessWidget {
  const _CashflowSummaryCard({
    required this.snapshot,
    required this.baseCurrency,
  });

  final MonthlyAnalyticsSnapshot snapshot;
  final String baseCurrency;

  @override
  Widget build(BuildContext context) {
    const Color incomeColor = Color(0xFF16A34A);
    final Color expenseColor = Theme.of(context).colorScheme.error;

    final int netMinor = snapshot.netCashflowMinor;
    final String netSign = netMinor > 0 ? '+' : (netMinor < 0 ? '-' : '');
    final Color netColor = netMinor > 0
        ? incomeColor
        : (netMinor < 0
              ? expenseColor
              : Theme.of(context).colorScheme.onSurface);

    final String formattedNet =
        '$netSign${MoneyUtils.format(netMinor.abs(), currencyCode: baseCurrency)}';

    final double? savingsRate = snapshot.savingsRatePercent;
    final String savingsBadgeText = savingsRate == null
        ? 'No income yet'
        : '${savingsRate.toStringAsFixed(0)}% saved';
    final Color savingsBadgeColor = savingsRate == null
        ? Theme.of(context).colorScheme.onSurfaceVariant
        : (savingsRate >= 0 ? incomeColor : expenseColor);

    final String entryCountLabel =
        '${snapshot.transactionCount} ${snapshot.transactionCount == 1 ? 'entry' : 'entries'}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Net Cashflow',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: savingsBadgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    savingsBadgeText,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: savingsBadgeColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    formattedNet,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: netColor,
                    ),
                  ),
                ),
                Text(
                  entryCountLabel,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Income',
                    amountText: MoneyUtils.format(
                      snapshot.totalIncomeMinor,
                      currencyCode: baseCurrency,
                    ),
                    icon: Icons.arrow_downward,
                    accentColor: incomeColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricTile(
                    label: 'Expenses',
                    amountText: MoneyUtils.format(
                      snapshot.totalExpenseMinor,
                      currencyCode: baseCurrency,
                    ),
                    icon: Icons.arrow_upward,
                    accentColor: expenseColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Compact tinted metric box used inside _CashflowSummaryCard for Income and Expenses
class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.amountText,
    required this.icon,
    required this.accentColor,
  });

  final String label;
  final String amountText;
  final IconData icon;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: accentColor),
              const SizedBox(width: 4),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            amountText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

// Reusable card shell giving each chart section a consistent title, subtitle, and padding
class _AnalyticsSectionCard extends StatelessWidget {
  const _AnalyticsSectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}
