import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/transaction_entry.dart';
import '../state/ledger_controller.dart';
import '../theme/ledger_painters.dart';
import '../theme/ledger_theme.dart';

/// Index-card styled modal sheet for writing or editing a transaction.
class EntryEditorSheet extends StatefulWidget {
  const EntryEditorSheet({
    super.key,
    this.existingEntry,
    required this.initialDate,
  });

  final TransactionEntry? existingEntry;
  final DateTime initialDate;

  static Future<void> show(
    BuildContext context, {
    TransactionEntry? existingEntry,
    required DateTime initialDate,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EntryEditorSheet(
        existingEntry: existingEntry,
        initialDate: initialDate,
      ),
    );
  }

  @override
  State<EntryEditorSheet> createState() => _EntryEditorSheetState();
}

class _EntryEditorSheetState extends State<EntryEditorSheet> {
  late EntryType _type;
  late PaymentTag _paymentTag;
  late DateTime _selectedDate;
  late TextEditingController _amountController;
  late TextEditingController _noteController;
  String? _amountError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEntry;
    _type = existing?.type ?? EntryType.expense;
    _paymentTag = existing?.paymentTag ?? PaymentTag.cash;
    _selectedDate = existing?.date ?? widget.initialDate;

    final initialAmount = existing != null
        ? (existing.amount == existing.amount.truncateToDouble()
            ? existing.amount.toInt().toString()
            : existing.amount.toStringAsFixed(2))
        : '';
    _amountController = TextEditingController(text: initialAmount);
    _noteController = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _save() async {
    final parsed = double.tryParse(_amountController.text.trim());
    if (parsed == null || parsed <= 0) {
      setState(() => _amountError = 'Enter a valid amount above ₹0');
      return;
    }

    final controller = LedgerScope.of(context);
    final existing = widget.existingEntry;
    if (existing != null) {
      await controller.updateEntry(
        existing.copyWith(
          amount: parsed,
          type: _type,
          note: _noteController.text.trim(),
          paymentTag: _paymentTag,
          dateStr: formatDateKey(_selectedDate),
        ),
      );
    } else {
      await controller.addEntry(
        amount: parsed,
        type: _type,
        note: _noteController.text.trim(),
        paymentTag: _paymentTag,
        date: _selectedDate,
      );
    }

    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final existing = widget.existingEntry;
    if (existing == null) return;
    final controller = LedgerScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await controller.deleteEntry(existing);
    if (mounted) {
      Navigator.of(context).pop();
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Deleted ${existing.note.isEmpty ? existing.type.displayLabel : existing.note} (${formatRupees(existing.amount)})',
          ),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () => controller.restoreDeletedEntry(existing),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    final controller = LedgerScope.of(context);
    final frequentNotes = controller.frequentNotes;
    final isExpense = _type == EntryType.expense;
    final activeInk = isExpense ? palette.expenseInk : palette.incomeInk;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        decoration: BoxDecoration(
          color: palette.paperAlt,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: palette.brassGold.withValues(alpha: 0.45),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: palette.cardShadow,
              blurRadius: 16,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: CustomPaint(
          painter: DashedFramePainter(
            color: palette.ruledLine,
            radius: 15,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Index card top red rule & handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.mutedInk.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.existingEntry == null
                          ? 'Write Ledger Entry'
                          : 'Edit Ledger Entry',
                      style: LedgerTheme.handwritten(
                        color: palette.ink,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    // Stamped Date Selector
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: _pickDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: palette.stampBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: palette.mutedInk.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 13,
                              color: palette.khataRed,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              DateFormat('dd MMM yyyy').format(_selectedDate),
                              style: LedgerTheme.typewriter(
                                color: palette.ink,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Divider(color: palette.marginLine.withValues(alpha: 0.6), height: 1),
                const SizedBox(height: 14),

                // Expense vs Income toggle
                Row(
                  children: [
                    Expanded(
                      child: _TypeToggleChip(
                        label: 'Expense',
                        selected: isExpense,
                        inkColor: palette.expenseInk,
                        onTap: () => setState(() => _type = EntryType.expense),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TypeToggleChip(
                        label: 'Income',
                        selected: !isExpense,
                        inkColor: palette.incomeInk,
                        onTap: () => setState(() => _type = EntryType.income),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Auto-focused ₹ Amount Input
                TextField(
                  controller: _amountController,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                  ],
                  style: LedgerTheme.inkBody(
                    color: activeInk,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: InputDecoration(
                    prefixText: '₹ ',
                    prefixStyle: LedgerTheme.inkBody(
                      color: activeInk,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                    hintText: '0',
                    hintStyle: LedgerTheme.inkBody(
                      color: palette.mutedInk.withValues(alpha: 0.45),
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                    ),
                    errorText: _amountError,
                    filled: true,
                    fillColor: palette.paper,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: palette.ruledLine),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: activeInk, width: 1.6),
                    ),
                  ),
                  onChanged: (_) {
                    if (_amountError != null) {
                      setState(() => _amountError = null);
                    }
                  },
                ),
                const SizedBox(height: 12),

                // 1-Tap Rubber-Stamp Payment Tag Chips (UPI / Cash / Card)
                Row(
                  children: [
                    Text(
                      'STAMP:',
                      style: LedgerTheme.typewriter(
                        color: palette.mutedInk,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: 8),
                    for (final tag in PaymentTag.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _PaymentStampChip(
                          tag: tag,
                          selected: _paymentTag == tag,
                          onTap: () => setState(() => _paymentTag = tag),
                        ),
                      ),
                  ],
                ),

                // Frequent Top-5 Note Paper-Slip Chips
                if (frequentNotes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: frequentNotes.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final note = frequentNotes[index];
                        return ActionChip(
                          label: Text(
                            note,
                            style: LedgerTheme.handwritten(
                              color: palette.ink,
                              fontSize: 15,
                            ),
                          ),
                          backgroundColor: palette.stickyNoteBg,
                          side: BorderSide(
                            color: palette.brassGold.withValues(alpha: 0.45),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          onPressed: () {
                            _noteController.text = note;
                            _noteController.selection = TextSelection.collapsed(
                              offset: note.length,
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 10),

                // Short Note Input
                TextField(
                  controller: _noteController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(),
                  style: LedgerTheme.inkBody(
                    color: palette.ink,
                    fontSize: 16,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Note (e.g., Chai & snacks, Auto fare)',
                    hintStyle: LedgerTheme.inkBody(
                      color: palette.mutedInk.withValues(alpha: 0.7),
                      fontSize: 14.5,
                    ),
                    filled: true,
                    fillColor: palette.paper,
                    prefixIcon: Icon(
                      Icons.edit_note_rounded,
                      color: palette.mutedInk,
                    ),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: palette.ruledLine, width: 1.4),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: palette.khataRed, width: 1.8),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Save / Delete Actions
                if (widget.existingEntry == null)
                  ElevatedButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.check_rounded),
                    label: Text(
                      'Ink This Entry',
                      style: LedgerTheme.handwritten(
                        color: const Color(0xFFFAF6EE),
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: activeInk,
                      foregroundColor: const Color(0xFFFAF6EE),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      OutlinedButton.icon(
                        key: const Key('delete_entry_btn'),
                        onPressed: _delete,
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: palette.expenseInk,
                        ),
                        label: Text(
                          'Delete',
                          style: LedgerTheme.handwritten(
                            color: palette.expenseInk,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: palette.expenseInk.withValues(alpha: 0.7),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _save,
                          icon: const Icon(Icons.check_rounded),
                          label: Text(
                            'Update Entry',
                            style: LedgerTheme.handwritten(
                              color: const Color(0xFFFAF6EE),
                              fontSize: 19,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: activeInk,
                            foregroundColor: const Color(0xFFFAF6EE),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeToggleChip extends StatelessWidget {
  const _TypeToggleChip({
    required this.label,
    required this.selected,
    required this.inkColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color inkColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? inkColor.withValues(alpha: 0.14) : palette.paper,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? inkColor : palette.ruledLine,
            width: selected ? 1.6 : 1.0,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: LedgerTheme.handwritten(
              color: selected ? inkColor : palette.mutedInk,
              fontSize: 18,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

class _PaymentStampChip extends StatelessWidget {
  const _PaymentStampChip({
    required this.tag,
    required this.selected,
    required this.onTap,
  });

  final PaymentTag tag;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? palette.khataRed.withValues(alpha: 0.15)
              : palette.paper,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? palette.khataRed : palette.mutedInk.withValues(alpha: 0.4),
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Text(
          tag.label,
          style: LedgerTheme.typewriter(
            color: selected ? palette.khataRed : palette.mutedInk,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
