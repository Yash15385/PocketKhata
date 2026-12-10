import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/transaction_entry.dart';
import '../theme/ledger_painters.dart';
import '../theme/ledger_theme.dart';

/// Torn sticky-note summary box pinned at the top of the daily ledger page.
class StickySummaryCard extends StatelessWidget {
  const StickySummaryCard({
    super.key,
    required this.totals,
    this.dailyBudgetLimit,
    this.todayMoneyRemaining,
    this.spentFromTreasure = 0,
  });

  final LedgerTotals totals;
  final double? dailyBudgetLimit;
  final double? todayMoneyRemaining;
  final double spentFromTreasure;

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    final net = totals.netBalance;
    final netColor = net >= 0 ? palette.incomeInk : palette.expenseInk;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
      child: CustomPaint(
        painter: TornStickyNotePainter(
          fillColor: palette.stickyNoteBg,
          borderColor: palette.brassGold.withValues(alpha: 0.42),
          shadowColor: palette.cardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _SummaryStat(
                      label: 'EXPENSE',
                      value: formatRupees(totals.totalExpense),
                      valueColor: palette.expenseInk,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 32,
                    color: palette.ruledLine,
                  ),
                  Expanded(
                    child: _SummaryStat(
                      label: 'INCOME',
                      value: formatRupees(totals.totalIncome),
                      valueColor: palette.incomeInk,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 32,
                    color: palette.ruledLine,
                  ),
                  Expanded(
                    child: _SummaryStat(
                      label: 'NET',
                      value: formatRupees(net),
                      valueColor: netColor,
                    ),
                  ),
                ],
              ),
              if (totals.totalIncome > 0 || spentFromTreasure > 0) ...[
                const SizedBox(height: 8),
                _PocketStatusStrip(
                  todayRemaining: todayMoneyRemaining ?? 0,
                  spentFromTreasure: spentFromTreasure,
                ),
              ],
              if (dailyBudgetLimit != null && dailyBudgetLimit! > 0) ...[
                const SizedBox(height: 10),
                _DailyBudgetLine(
                  spent: totals.totalExpense,
                  limit: dailyBudgetLimit!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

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
            fontSize: 10.5,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: LedgerTheme.inkBody(
              color: valueColor,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _PocketStatusStrip extends StatelessWidget {
  const _PocketStatusStrip({
    required this.todayRemaining,
    required this.spentFromTreasure,
  });

  final double todayRemaining;
  final double spentFromTreasure;

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    final hasTodayLeft = todayRemaining > 0.001;
    final usedTreasure = spentFromTreasure > 0.001;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: palette.paper.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: palette.ruledLine),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            hasTodayLeft
                ? "Today's money left: ${formatRupees(todayRemaining)}"
                : "Today's money: ₹0",
            style: LedgerTheme.typewriter(
              color: hasTodayLeft ? palette.incomeInk : palette.mutedInk,
              fontSize: 11,
            ),
          ),
          if (usedTreasure)
            Text(
              'Treasure used: ${formatRupees(spentFromTreasure)}',
              style: LedgerTheme.typewriter(
                color: palette.brassGold,
                fontSize: 11,
              ),
            ),
        ],
      ),
    );
  }
}

class _DailyBudgetLine extends StatelessWidget {
  const _DailyBudgetLine({
    required this.spent,
    required this.limit,
  });

  final double spent;
  final double limit;

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    final ratio = limit > 0 ? (spent / limit) : 0.0;
    final remaining = limit - spent;
    final isOver = remaining < 0;
    final fillColor = ratio >= 0.85 ? palette.expenseInk : palette.incomeInk;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Daily Budget (${formatRupees(limit)})',
              style: LedgerTheme.handwritten(
                color: palette.mutedInk,
                fontSize: 14.5,
              ),
            ),
            Text(
              isOver
                  ? 'Over by ${formatRupees(remaining.abs())}'
                  : '${formatRupees(remaining)} left',
              style: LedgerTheme.typewriter(
                color: isOver ? palette.expenseInk : palette.incomeInk,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 11,
          child: CustomPaint(
            painter: HandDrawnBudgetBarPainter(
              progress: ratio,
              fillColor: fillColor,
              inkColor: palette.ink,
              trackColor: palette.paper,
            ),
          ),
        ),
      ],
    );
  }
}
