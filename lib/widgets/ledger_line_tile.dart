import 'package:material_ui/material_ui.dart';

import '../models/transaction_entry.dart';
import '../theme/ledger_theme.dart';

/// Single transaction row aligned cleanly on a ruled notebook line.
class LedgerLineTile extends StatelessWidget {
  const LedgerLineTile({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onDismissed,
    this.lineHeight = 56.0,
    this.showDateSubtitle = false,
  });

  final TransactionEntry entry;
  final VoidCallback onTap;
  final VoidCallback onDismissed;
  final double lineHeight;
  final bool showDateSubtitle;

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    final isExpense = entry.type == EntryType.expense;
    final amountColor = isExpense ? palette.expenseInk : palette.incomeInk;
    final displayNote = entry.note.trim().isEmpty
        ? (isExpense ? 'Expense' : 'Income')
        : entry.note;

    return Dismissible(
      key: ValueKey('entry_${entry.id}_${entry.createdAt}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismissed(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: palette.expenseInk.withValues(alpha: 0.16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline_rounded, color: palette.expenseInk),
            const SizedBox(width: 6),
            Text(
              'Erase',
              style: LedgerTheme.handwritten(
                color: palette.expenseInk,
                fontSize: 17,
              ),
            ),
          ],
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: lineHeight,
          child: Padding(
            padding: const EdgeInsets.only(left: 12, right: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Left margin marker inside the red margin column
                SizedBox(
                  width: 34,
                  child: Center(
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: amountColor.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // Note + Stamp badge
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              displayNote,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LedgerTheme.inkBody(
                                color: palette.ink,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _InkStampBadge(tag: entry.paymentTag),
                        ],
                      ),
                      if (showDateSubtitle)
                        Text(
                          entry.dateStr,
                          style: LedgerTheme.typewriter(
                            color: palette.mutedInk,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Right-aligned ₹ amount in red or green ink
                Text(
                  '${isExpense ? '-' : '+'}${formatRupees(entry.amount)}',
                  style: LedgerTheme.inkBody(
                    color: amountColor,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InkStampBadge extends StatelessWidget {
  const _InkStampBadge({required this.tag});

  final PaymentTag tag;

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    final Color stampColor;
    switch (tag) {
      case PaymentTag.upi:
        stampColor = const Color(0xFF1E5F8A);
      case PaymentTag.cash:
        stampColor = palette.brassGold;
      case PaymentTag.card:
        stampColor = palette.khataRed;
    }

    return Transform.rotate(
      angle: -0.04,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
        decoration: BoxDecoration(
          color: stampColor.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: stampColor.withValues(alpha: 0.60),
            width: 0.9,
          ),
        ),
        child: Text(
          tag.label.toUpperCase(),
          style: LedgerTheme.typewriter(
            color: stampColor,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }
}
