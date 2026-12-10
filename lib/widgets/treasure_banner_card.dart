import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/transaction_entry.dart';
import '../models/treasure_models.dart';
import '../state/ledger_controller.dart';
import '../theme/ledger_painters.dart';
import '../theme/ledger_theme.dart';

/// Top banner showing leftover money accumulated in the Treasure from all previous days.
/// Tapping requires entering the separate Treasure password to inspect the daily breakdown.
class TreasureBannerCard extends StatelessWidget {
  const TreasureBannerCard({super.key});

  Future<void> _onTap(BuildContext context) async {
    final controller = LedgerScope.of(context);

    if (!controller.treasureAuthEnabled) {
      final created = await openPasswordSetup(context, controller);
      if (created && context.mounted) {
        await _showVaultSheet(context);
      }
      return;
    }

    final unlocked = await _showUnlockTreasureDialog(context, controller);
    if (unlocked && context.mounted) {
      await _showVaultSheet(context);
    }
  }

  /// Opens the dialog to create or update the separate Treasure password.
  static Future<bool> openPasswordSetup(
    BuildContext context,
    LedgerController controller,
  ) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _SetTreasurePasswordDialog(controller: controller),
    );
    return saved == true;
  }

  static Future<bool> _showUnlockTreasureDialog(
    BuildContext context,
    LedgerController controller,
  ) async {
    final unlocked = await showDialog<bool>(
      context: context,
      builder: (_) => _UnlockTreasureDialog(controller: controller),
    );
    return unlocked == true;
  }

  static Future<void> _showVaultSheet(BuildContext context) {
    final controller = LedgerScope.of(context);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LedgerScope(
        controller: controller,
        child: _TreasureVaultSheet(
          onChangePassword: () => openPasswordSetup(context, controller),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = LedgerScope.of(context);
    final palette = LedgerTheme.paletteOf(context);
    final pastTotal = controller.treasureBalanceBeforeToday;
    final todayNet = controller.dayTotals.netBalance;
    final liveTreasure = controller.projectedTreasureAfterToday;
    final treasureColor =
        liveTreasure >= 0 ? palette.brassGold : palette.expenseInk;
    final String subtitleText;
    if (todayNet > 0.001) {
      subtitleText =
          'PAST ${formatRupees(pastTotal)} + TODAY +${formatRupees(todayNet)}';
    } else if (todayNet < -0.001) {
      subtitleText =
          'PAST ${formatRupees(pastTotal)} • TODAY -${formatRupees(todayNet.abs())}';
    } else {
      subtitleText = 'PAST ${formatRupees(pastTotal)} • TODAY ₹0';
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 2),
      child: Material(
        color: palette.paperAlt,
        borderRadius: BorderRadius.circular(11),
        elevation: 1,
        shadowColor: palette.cardShadow,
        child: InkWell(
          key: const Key('treasure_banner_btn'),
          borderRadius: BorderRadius.circular(11),
          onTap: () => _onTap(context),
          child: CustomPaint(
            painter: DashedFramePainter(
              color: palette.brassGold.withValues(alpha: 0.72),
              radius: 11,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: palette.brassGold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: palette.brassGold.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Icon(
                      Icons.savings_rounded,
                      size: 19,
                      color: palette.brassGold,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Treasure',
                              style: LedgerTheme.handwritten(
                                color: palette.ink,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                height: 1.0,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              controller.treasureAuthEnabled
                                  ? Icons.lock_outline_rounded
                                  : Icons.key_rounded,
                              size: 13,
                              color: palette.mutedInk,
                            ),
                          ],
                        ),
                        Text(
                          subtitleText,
                          style: LedgerTheme.typewriter(
                            color: palette.mutedInk,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    formatRupees(liveTreasure),
                    key: const Key('treasure_total_text'),
                    style: LedgerTheme.inkBody(
                      color: treasureColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: palette.mutedInk,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SetTreasurePasswordDialog extends StatefulWidget {
  const _SetTreasurePasswordDialog({required this.controller});

  final LedgerController controller;

  @override
  State<_SetTreasurePasswordDialog> createState() =>
      _SetTreasurePasswordDialogState();
}

class _SetTreasurePasswordDialogState
    extends State<_SetTreasurePasswordDialog> {
  late AuthMode _mode;
  final TextEditingController _firstCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _mode = widget.controller.treasureAuthMode;
  }

  @override
  void dispose() {
    _firstCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final a = _firstCtrl.text.trim();
    final b = _confirmCtrl.text.trim();
    if (_mode == AuthMode.pin4 && !RegExp(r'^\d{4}$').hasMatch(a)) {
      setState(() => _errorMsg = 'PIN must be exactly 4 digits.');
      return;
    }
    if (_mode == AuthMode.password && a.length < 4) {
      setState(() => _errorMsg = 'Use at least 4 characters.');
      return;
    }
    if (a != b) {
      setState(() => _errorMsg = 'Entries do not match.');
      return;
    }
    try {
      await widget.controller.setTreasureSecret(a, mode: _mode);
      if (mounted) Navigator.of(context).pop(true);
    } on ArgumentError catch (e) {
      if (mounted) {
        setState(() => _errorMsg = e.message?.toString() ?? '$e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Set Treasure Password'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Use a different password or PIN from your main app lock to open your Treasure breakdown.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            SegmentedButton<AuthMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: AuthMode.password,
                  label: Text('Password'),
                ),
                ButtonSegment(
                  value: AuthMode.pin4,
                  label: Text('4-Digit PIN'),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (sel) {
                setState(() {
                  _mode = sel.first;
                  _firstCtrl.clear();
                  _confirmCtrl.clear();
                  _errorMsg = null;
                });
              },
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('treasure_setup_field'),
              controller: _firstCtrl,
              obscureText: true,
              autofocus: true,
              keyboardType: _mode == AuthMode.pin4
                  ? TextInputType.number
                  : TextInputType.text,
              maxLength: _mode == AuthMode.pin4 ? 4 : null,
              inputFormatters: _mode == AuthMode.pin4
                  ? [FilteringTextInputFormatter.digitsOnly]
                  : null,
              decoration: InputDecoration(
                labelText: _mode == AuthMode.pin4
                    ? 'Treasure 4-Digit PIN'
                    : 'Treasure Password',
              ),
            ),
            TextField(
              key: const Key('treasure_confirm_field'),
              controller: _confirmCtrl,
              obscureText: true,
              keyboardType: _mode == AuthMode.pin4
                  ? TextInputType.number
                  : TextInputType.text,
              maxLength: _mode == AuthMode.pin4 ? 4 : null,
              inputFormatters: _mode == AuthMode.pin4
                  ? [FilteringTextInputFormatter.digitsOnly]
                  : null,
              decoration: InputDecoration(
                labelText: _mode == AuthMode.pin4
                    ? 'Confirm Treasure PIN'
                    : 'Confirm Treasure Password',
                errorText: _errorMsg,
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const Key('save_treasure_pw_btn'),
          onPressed: _submit,
          child: const Text('Save & Open'),
        ),
      ],
    );
  }
}

class _UnlockTreasureDialog extends StatefulWidget {
  const _UnlockTreasureDialog({required this.controller});

  final LedgerController controller;

  @override
  State<_UnlockTreasureDialog> createState() => _UnlockTreasureDialogState();
}

class _UnlockTreasureDialogState extends State<_UnlockTreasureDialog> {
  final TextEditingController _ctrl = TextEditingController();
  String? _errorMsg;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _tryUnlock() async {
    final ok = await widget.controller.verifyTreasureSecret(_ctrl.text.trim());
    if (ok) {
      if (mounted) Navigator.of(context).pop(true);
    } else if (mounted) {
      setState(() {
        _errorMsg = widget.controller.treasureAuthMode == AuthMode.pin4
            ? 'Incorrect Treasure PIN.'
            : 'Incorrect Treasure password.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.controller.treasureAuthMode;
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.savings_outlined),
          SizedBox(width: 8),
          Text('Unlock Treasure'),
        ],
      ),
      content: TextField(
        key: const Key('treasure_unlock_field'),
        controller: _ctrl,
        obscureText: true,
        autofocus: true,
        keyboardType:
            mode == AuthMode.pin4 ? TextInputType.number : TextInputType.text,
        maxLength: mode == AuthMode.pin4 ? 4 : null,
        inputFormatters: mode == AuthMode.pin4
            ? [FilteringTextInputFormatter.digitsOnly]
            : null,
        decoration: InputDecoration(
          labelText: mode == AuthMode.pin4
              ? 'Enter Treasure 4-Digit PIN'
              : 'Enter Treasure Password',
          errorText: _errorMsg,
        ),
        onSubmitted: (_) => _tryUnlock(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const Key('treasure_unlock_submit_btn'),
          onPressed: _tryUnlock,
          child: const Text('Open Vault'),
        ),
      ],
    );
  }
}

class _TreasureVaultSheet extends StatelessWidget {
  const _TreasureVaultSheet({
    required this.onChangePassword,
  });

  final VoidCallback onChangePassword;

  @override
  Widget build(BuildContext context) {
    final controller = LedgerScope.of(context);
    final palette = LedgerTheme.paletteOf(context);
    final history = controller.treasureHistory;
    final pastTotal = controller.treasureBalanceBeforeToday;
    final todayNet = controller.dayTotals.netBalance;
    final projected = controller.projectedTreasureAfterToday;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 48, 10, 10),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      decoration: BoxDecoration(
        color: palette.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: palette.brassGold.withValues(alpha: 0.7),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.cardShadow,
            blurRadius: 16,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 12, 10),
            child: Row(
              children: [
                Icon(Icons.savings_rounded, color: palette.brassGold, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Treasure Vault',
                        style: LedgerTheme.handwritten(
                          color: palette.khataRed,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'DAILY LEFTOVERS ADDED TO TREASURE',
                        style: LedgerTheme.typewriter(
                          color: palette.mutedInk,
                          fontSize: 9.5,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: onChangePassword,
                  icon: const Icon(Icons.key_rounded, size: 16),
                  label: const Text('Change Key'),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.stickyNoteBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: palette.brassGold.withValues(alpha: 0.55),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _VaultMetric(
                      label: 'PAST DAYS',
                      value: formatRupees(pastTotal),
                      color: pastTotal >= 0
                          ? palette.brassGold
                          : palette.expenseInk,
                    ),
                  ),
                  Expanded(
                    child: _VaultMetric(
                      label: 'TODAY NET',
                      value:
                          '${todayNet >= 0 ? '+' : ''}${formatRupees(todayNet)}',
                      color: todayNet >= 0
                          ? palette.incomeInk
                          : palette.expenseInk,
                    ),
                  ),
                  Expanded(
                    child: _VaultMetric(
                      label: 'TOTAL TREASURE',
                      value: formatRupees(projected),
                      color: projected >= 0
                          ? palette.incomeInk
                          : palette.expenseInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Flexible(
            child: history.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No previous days yet. Any leftover money at the end of a day gets added here automatically!',
                      textAlign: TextAlign.center,
                      style: LedgerTheme.handwritten(
                        color: palette.mutedInk,
                        fontSize: 18,
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                    itemCount: history.length,
                    separatorBuilder: (_, _) =>
                        Divider(color: palette.ruledLine, height: 1),
                    itemBuilder: (context, index) {
                      final DailyTreasureRecord rec = history[index];
                      final net = rec.netContribution;
                      final netColor =
                          net >= 0 ? palette.incomeInk : palette.expenseInk;
                      final dateLabel = DateFormat('EEE, dd MMM yyyy')
                          .format(DateTime.parse(rec.dateStr));
                      return ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        title: Text(
                          dateLabel,
                          style: LedgerTheme.inkBody(
                            color: palette.ink,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          'Got ${formatRupees(rec.income)}  •  Spent ${formatRupees(rec.expense)}',
                          style: LedgerTheme.typewriter(
                            color: palette.mutedInk,
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        trailing: Text(
                          '${net >= 0 ? '+' : ''}${formatRupees(net)}',
                          style: LedgerTheme.inkBody(
                            color: netColor,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _VaultMetric extends StatelessWidget {
  const _VaultMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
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
            fontSize: 9.5,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: LedgerTheme.inkBody(
              color: color,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
