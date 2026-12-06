import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/app_settings.dart';
import '../models/transaction_entry.dart';
import '../state/ledger_controller.dart';
import '../theme/ledger_painters.dart';
import '../theme/ledger_theme.dart';

/// Graph-paper Summary screen with Daily / Monthly / Yearly totals and Expense vs Income bar chart.
class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key});

  String _windowTitle(LedgerController controller) {
    switch (controller.summaryPeriod) {
      case SummaryPeriod.daily:
        final end = controller.selectedDate;
        final start = end.subtract(const Duration(days: 6));
        return '${DateFormat('d MMM').format(start)} – ${DateFormat('d MMM yyyy').format(end)}';
      case SummaryPeriod.monthly:
        return DateFormat('MMMM yyyy').format(
          DateTime(controller.summaryYear, controller.summaryMonth, 1),
        );
      case SummaryPeriod.yearly:
        return '${controller.summaryYear}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = LedgerScope.of(context);
    final palette = LedgerTheme.paletteOf(context);
    final buckets = controller.chartBuckets;
    final totals = controller.summaryTotals;

    double maxVal = 100;
    for (final b in buckets) {
      maxVal = math.max(maxVal, math.max(b.expense, b.income));
    }
    final chartMaxY = (maxVal * 1.18).ceilToDouble();

    return Scaffold(
      backgroundColor: palette.paper,
      body: CustomPaint(
        painter: GraphPaperPainter(palette: palette),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Summary Sheet',
                      style: LedgerTheme.handwritten(
                        color: palette.khataRed,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    // Daily / Monthly / Yearly toggle
                    SegmentedButton<SummaryPeriod>(
                      showSelectedIcon: false,
                      style: ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        textStyle: WidgetStatePropertyAll(
                          LedgerTheme.typewriter(
                            color: palette.ink,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                      segments: SummaryPeriod.values
                          .map(
                            (p) => ButtonSegment(
                              value: p,
                              label: Text(p.label),
                            ),
                          )
                          .toList(),
                      selected: {controller.summaryPeriod},
                      onSelectionChanged: (sel) =>
                          controller.setSummaryPeriod(sel.first),
                    ),
                  ],
                ),
              ),

              // Window Stepper
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => controller.stepSummaryWindow(-1),
                      icon: Icon(Icons.chevron_left_rounded, color: palette.ink),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: palette.stampBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: palette.brassGold.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        _windowTitle(controller),
                        style: LedgerTheme.typewriter(
                          color: palette.ink,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => controller.stepSummaryWindow(1),
                      icon: Icon(Icons.chevron_right_rounded, color: palette.ink),
                    ),
                  ],
                ),
              ),

              // Period Totals Stamped Ledger Box
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: CustomPaint(
                  painter: DashedFramePainter(
                    color: palette.brassGold.withValues(alpha: 0.65),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: palette.paperAlt.withValues(alpha: 0.90),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _PeriodStat(
                            label: 'EXPENSE',
                            amount: totals.totalExpense,
                            color: palette.expenseInk,
                          ),
                        ),
                        Expanded(
                          child: _PeriodStat(
                            label: 'INCOME',
                            amount: totals.totalIncome,
                            color: palette.incomeInk,
                          ),
                        ),
                        Expanded(
                          child: _PeriodStat(
                            label: 'NET',
                            amount: totals.netBalance,
                            color: totals.netBalance >= 0
                                ? palette.incomeInk
                                : palette.expenseInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Legend
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _LegendDot(color: palette.expenseInk, label: 'Expense'),
                    const SizedBox(width: 14),
                    _LegendDot(color: palette.incomeInk, label: 'Income'),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Bar Chart on Graph Paper
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 18, 18),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 18, 12, 10),
                    decoration: BoxDecoration(
                      color: palette.paper.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: palette.ruledLine, width: 1.2),
                    ),
                    child: buckets.every((b) => b.expense == 0 && b.income == 0)
                        ? Center(
                            child: Text(
                              'No entries recorded for this period yet.',
                              style: LedgerTheme.handwritten(
                                color: palette.mutedInk,
                                fontSize: 20,
                              ),
                            ),
                          )
                        : BarChart(
                            BarChartData(
                              maxY: chartMaxY,
                              barTouchData: BarTouchData(
                                enabled: true,
                                touchTooltipData: BarTouchTooltipData(
                                  getTooltipColor: (_) => palette.paperAlt,
                                  getTooltipItem: (group, groupIdx, rod, rodIdx) {
                                    final b = buckets[group.x.toInt()];
                                    final kind =
                                        rodIdx == 0 ? 'Expense' : 'Income';
                                    return BarTooltipItem(
                                      '${b.tooltipLabel}\n$kind: ${formatRupees(rod.toY)}',
                                      LedgerTheme.inkBody(
                                        color: rodIdx == 0
                                            ? palette.expenseInk
                                            : palette.incomeInk,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              titlesData: FlTitlesData(
                                topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 48,
                                    getTitlesWidget: (val, meta) {
                                      if (val == 0) return const SizedBox.shrink();
                                      final label = val >= 1000
                                          ? '₹${(val / 1000).toStringAsFixed(val % 1000 == 0 ? 0 : 1)}k'
                                          : '₹${val.toInt()}';
                                      return Padding(
                                        padding: const EdgeInsets.only(right: 4),
                                        child: Text(
                                          label,
                                          style: LedgerTheme.typewriter(
                                            color: palette.mutedInk,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w400,
                                          ),
                                          textAlign: TextAlign.right,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 26,
                                    getTitlesWidget: (value, meta) {
                                      final idx = value.toInt();
                                      if (idx < 0 || idx >= buckets.length) {
                                        return const SizedBox.shrink();
                                      }
                                      if (buckets.length > 15 &&
                                          idx % 5 != 0 &&
                                          idx != buckets.length - 1) {
                                        return const SizedBox.shrink();
                                      }
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Text(
                                          buckets[idx].label,
                                          style: LedgerTheme.typewriter(
                                            color: palette.mutedInk,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              gridData: FlGridData(
                                show: true,
                                drawVerticalLine: false,
                                getDrawingHorizontalLine: (_) => FlLine(
                                  color: palette.ruledLine,
                                  strokeWidth: 1,
                                  dashArray: [4, 4],
                                ),
                              ),
                              borderData: FlBorderData(
                                show: true,
                                border: Border(
                                  left: BorderSide(color: palette.marginLine),
                                  bottom: BorderSide(color: palette.ink.withValues(alpha: 0.45)),
                                ),
                              ),
                              barGroups: List.generate(buckets.length, (i) {
                                final b = buckets[i];
                                final rodWidth = buckets.length > 20 ? 4.5 : 8.5;
                                return BarChartGroupData(
                                  x: i,
                                  barsSpace: 2,
                                  barRods: [
                                    BarChartRodData(
                                      toY: b.expense,
                                      width: rodWidth,
                                      color: palette.expenseInk,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(3),
                                      ),
                                    ),
                                    BarChartRodData(
                                      toY: b.income,
                                      width: rodWidth,
                                      color: palette.incomeInk,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(3),
                                      ),
                                    ),
                                  ],
                                );
                              }),
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PeriodStat extends StatelessWidget {
  const _PeriodStat({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final double amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: LedgerTheme.typewriter(
            color: palette.mutedInk,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            formatRupees(amount),
            style: LedgerTheme.inkBody(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: LedgerTheme.handwritten(
            color: palette.ink,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}
