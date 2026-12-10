import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/transaction_entry.dart';
import '../state/ledger_controller.dart';
import '../theme/ledger_painters.dart';
import '../theme/ledger_theme.dart';
import '../widgets/entry_editor_sheet.dart';
import '../widgets/khata_logo.dart';
import '../widgets/ledger_line_tile.dart';
import '../widgets/sticky_summary_card.dart';
import '../widgets/treasure_banner_card.dart';

/// Main Day-Wise Ruled Pocket Ledger screen.
class HomeLedgerScreen extends StatefulWidget {
  const HomeLedgerScreen({
    super.key,
    required this.onOpenSecuritySettings,
  });

  final VoidCallback onOpenSecuritySettings;

  @override
  State<HomeLedgerScreen> createState() => _HomeLedgerScreenState();
}

class _HomeLedgerScreenState extends State<HomeLedgerScreen> {
  final ScrollController _scrollController = ScrollController();
  double _scrollOffset = 0.0;

  static const double _lineHeight = 56.0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (mounted) {
        setState(() => _scrollOffset = _scrollController.offset);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(BuildContext context) async {
    final controller = LedgerScope.of(context);
    final picked = await showDatePicker(
      context: context,
      initialDate: controller.selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      await controller.selectDate(picked);
    }
  }

  void _handleLockTap(BuildContext context) {
    final controller = LedgerScope.of(context);
    if (controller.authEnabled) {
      controller.lockNow();
      return;
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ledger Lock Not Set'),
        content: const Text(
          'Would you like to enable a 4-digit PIN or password in Settings to lock your Pocket Khata?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Later'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.onOpenSecuritySettings();
            },
            child: const Text('Set PIN/Password'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteWithUndo(
    BuildContext context,
    TransactionEntry entry,
  ) async {
    final controller = LedgerScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await controller.deleteEntry(entry);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Erased ${entry.note.isEmpty ? entry.type.displayLabel : entry.note} (${formatRupees(entry.amount)})',
        ),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () => controller.restoreDeletedEntry(entry),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteEntry(
    BuildContext context,
    TransactionEntry entry,
  ) async {
    final label = entry.note.isEmpty ? entry.type.displayLabel : entry.note;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Entry?'),
        content: Text('Delete "$label" (${formatRupees(entry.amount)})?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _deleteWithUndo(context, entry);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = LedgerScope.of(context);
    final palette = LedgerTheme.paletteOf(context);
    final entries = controller.dayEntries;
    final date = controller.selectedDate;
    final isToday = formatDateKey(date) == formatDateKey(DateTime.now());

    return Scaffold(
      backgroundColor: palette.paper,
      body: SafeArea(
        child: Column(
          children: [
            // Top Notebook Header
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 12, 4),
              child: Row(
                children: [
                  const KhataLogo(size: 34, showShadow: false),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pocket Khata',
                          style: LedgerTheme.handwritten(
                            color: palette.khataRed,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                          ),
                        ),
                        if (isToday)
                          Text(
                            'TODAY\'S PAGE',
                            style: LedgerTheme.typewriter(
                              color: palette.mutedInk,
                              fontSize: 9.5,
                              letterSpacing: 1.0,
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Previous Day / Stamped Date Block / Next Day
                  IconButton(
                    key: const Key('prev_day_btn'),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Previous Day',
                    icon: Icon(Icons.chevron_left_rounded, color: palette.ink),
                    onPressed: controller.previousDay,
                  ),
                  InkWell(
                    key: const Key('date_stamp_btn'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _pickDate(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: palette.stampBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: palette.khataRed.withValues(alpha: 0.55),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            DateFormat('EEE, dd MMM').format(date).toUpperCase(),
                            style: LedgerTheme.typewriter(
                              color: palette.khataRed,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.calendar_month_rounded,
                            size: 14,
                            color: palette.khataRed,
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('next_day_btn'),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Next Day',
                    icon: Icon(Icons.chevron_right_rounded, color: palette.ink),
                    onPressed: controller.nextDay,
                  ),
                  IconButton(
                    key: const Key('lock_now_btn'),
                    visualDensity: VisualDensity.compact,
                    tooltip: controller.authEnabled
                        ? 'Lock Khata'
                        : 'Set Khata Lock',
                    icon: Icon(
                      controller.authEnabled
                          ? Icons.lock_outline_rounded
                          : Icons.lock_open_rounded,
                      color: palette.khataRed,
                      size: 21,
                    ),
                    onPressed: () => _handleLockTap(context),
                  ),
                ],
              ),
            ),

            // Cumulative Treasure Banner from Previous Days
            const TreasureBannerCard(),

            // Sticky Note Day Summary
            StickySummaryCard(
              totals: controller.dayTotals,
              dailyBudgetLimit: controller.dailyBudgetLimit,
              todayMoneyRemaining: controller.todayMoneyRemaining,
              spentFromTreasure: controller.spentFromTreasure,
            ),

            // Ruled Paper Transaction List (tap blank space anywhere to add entry)
            Expanded(
              child: ClipRect(
                child: CustomPaint(
                  painter: RuledPaperPainter(
                    palette: palette,
                    lineSpacing: _lineHeight,
                    marginX: 48.0,
                    scrollOffset: _scrollOffset,
                  ),
                  child: CustomScrollView(
                    controller: _scrollController,
                    slivers: [
                      if (entries.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: GestureDetector(
                            key: const Key('blank_ledger_tap_area'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => EntryEditorSheet.show(
                              context,
                              initialDate: date,
                            ),
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 40,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.menu_book_rounded,
                                      size: 42,
                                      color: palette.mutedInk
                                          .withValues(alpha: 0.45),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Blank page for ${DateFormat('dd MMM yyyy').format(date)}',
                                      textAlign: TextAlign.center,
                                      style: LedgerTheme.handwritten(
                                        color: palette.mutedInk,
                                        fontSize: 22,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Tap anywhere on this page to write an entry.',
                                      textAlign: TextAlign.center,
                                      style: LedgerTheme.inkBody(
                                        color: palette.mutedInk
                                            .withValues(alpha: 0.8),
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        )
                      else ...[
                        SliverList.builder(
                          itemCount: entries.length,
                          itemBuilder: (context, index) {
                            final entry = entries[index];
                            return LedgerLineTile(
                              entry: entry,
                              lineHeight: _lineHeight,
                              fundingAllocation:
                                  controller.allocationForEntry(entry),
                              onTap: () => EntryEditorSheet.show(
                                context,
                                existingEntry: entry,
                                initialDate: date,
                              ),
                              onLongPress: () => _confirmDeleteEntry(context, entry),
                              onDismissed: () => _deleteWithUndo(context, entry),
                            );
                          },
                        ),
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: GestureDetector(
                            key: const Key('blank_ledger_tap_area'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => EntryEditorSheet.show(
                              context,
                              initialDate: date,
                            ),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 112),
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  left: 60,
                                  top: 14,
                                  bottom: 24,
                                ),
                                child: Align(
                                  alignment: Alignment.topLeft,
                                  child: Text(
                                    'Tap blank page to add entry...',
                                    style: LedgerTheme.handwritten(
                                      color: palette.mutedInk
                                          .withValues(alpha: 0.55),
                                      fontSize: 17,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
