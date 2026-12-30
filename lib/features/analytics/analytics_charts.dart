import 'dart:math' as math;

import 'package:intl/intl.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/utils/money_utils.dart';

import 'analytics_providers.dart';

const List<Color> _kCategoryPalette = [
  Color(0xFF2563EB),
  Color(0xFF16A34A),
  Color(0xFFD97706),
  Color(0xFF9333EA),
  Color(0xFFDC2626),
  Color(0xFF0891B2),
];

// Reusable donut ring + legend displaying the active month's expense breakdown
class CategoryDonutChart extends StatelessWidget {
  const CategoryDonutChart({
    super.key,
    required this.breakdown,
    required this.totalExpenseMinor,
    required this.baseCurrency,
  });

  final List<CategorySpend> breakdown;

  final int totalExpenseMinor;

  final String baseCurrency;

  @override
  Widget build(BuildContext context) {
    if (breakdown.isEmpty || totalExpenseMinor <= 0) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(child: Text('No expenses recorded for this month yet.')),
      );
    }

    final String formattedTotal = MoneyUtils.format(
      totalExpenseMinor,
      currencyCode: baseCurrency,
    );

    return Column(
      children: [
        SizedBox(
          width: 170,
          height: 170,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size.square(170),
                painter: _DonutRingPainter(
                  breakdown: breakdown,
                  strokeWidth: 22,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Spent',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formattedTotal,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        ...List<Widget>.generate(breakdown.length, (int index) {
          final CategorySpend item = breakdown[index];

          final Color sliceColor =
              _kCategoryPalette[index % _kCategoryPalette.length];
          final int percent = (item.shareRatio * 100).round();

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: sliceColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.category,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '$percent%',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  MoneyUtils.format(
                    item.amountMinor,
                    currencyCode: baseCurrency,
                  ),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

// Low-level Canvas painter that draws proportional colored arcs around a circle
class _DonutRingPainter extends CustomPainter {
  const _DonutRingPainter({required this.breakdown, required this.strokeWidth});

  final List<CategorySpend> breakdown;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (math.min(size.width, size.height) - strokeWidth) / 2,
    );

    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    double startAngle = -math.pi / 2;

    for (int index = 0; index < breakdown.length; index++) {
      final CategorySpend item = breakdown[index];
      final double rawSweep = item.shareRatio * 2 * math.pi;

      final double gap = breakdown.length > 1
          ? math.min(0.04, rawSweep * 0.25)
          : 0.0;
      final double sweepAngle = rawSweep - gap;

      paint.color = _kCategoryPalette[index % _kCategoryPalette.length];

      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);

      startAngle += rawSweep;
    }
  }

  // Repaints only when Riverpod emits a new breakdown list or stroke thickness changes
  @override
  bool shouldRepaint(covariant _DonutRingPainter oldDelegate) {
    return oldDelegate.breakdown != breakdown ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

// Reusable 6-month grouped bar chart comparing monthly Income vs. Expenses
class CashflowTrendChart extends StatelessWidget {
  const CashflowTrendChart({
    super.key,
    required this.trend,
    required this.baseCurrency,
  });

  final List<MonthlyCashflowPoint> trend;

  final String baseCurrency;

  @override
  Widget build(BuildContext context) {
    int maxMinor = 0;
    for (final MonthlyCashflowPoint point in trend) {
      if (point.incomeMinor > maxMinor) maxMinor = point.incomeMinor;
      if (point.expenseMinor > maxMinor) maxMinor = point.expenseMinor;
    }

    if (maxMinor == 0) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Text('No income or expenses recorded in the last 6 months.'),
        ),
      );
    }

    const Color incomeColor = Color(0xFF16A34A);
    final Color expenseColor = Theme.of(context).colorScheme.error;
    final Color emptyBarColor = Theme.of(
      context,
    ).colorScheme.surfaceContainerHighest;
    const double maxBarHeight = 110;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Peak: ${MoneyUtils.format(maxMinor, currencyCode: baseCurrency)}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            Row(
              children: [
                const _LegendChip(label: 'Income', color: incomeColor),
                const SizedBox(width: 12),
                _LegendChip(label: 'Expense', color: expenseColor),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        SizedBox(
          height: maxBarHeight + 34,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List<Widget>.generate(trend.length, (int index) {
              final MonthlyCashflowPoint point = trend[index];

              final bool isActiveMonth = index == trend.length - 1;

              final double incomeHeight = point.incomeMinor == 0
                  ? 3
                  : math.max(6, (point.incomeMinor / maxMinor) * maxBarHeight);
              final double expenseHeight = point.expenseMinor == 0
                  ? 3
                  : math.max(6, (point.expenseMinor / maxMinor) * maxBarHeight);

              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _TrendBar(
                          height: incomeHeight,
                          color: point.incomeMinor == 0
                              ? emptyBarColor
                              : incomeColor,
                        ),
                        const SizedBox(width: 4),
                        _TrendBar(
                          height: expenseHeight,
                          color: point.expenseMinor == 0
                              ? emptyBarColor
                              : expenseColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      DateFormat.MMM().format(point.month),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: isActiveMonth
                            ? FontWeight.w700
                            : FontWeight.normal,
                        color: isActiveMonth
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

// Small rounded vertical bar used inside CashflowTrendChart
class _TrendBar extends StatelessWidget {
  const _TrendBar({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
      ),
    );
  }
}

// Compact colored dot + label pair for the bar chart legend
class _LegendChip extends StatelessWidget {
  const _LegendChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
