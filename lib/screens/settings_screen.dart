import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/app_settings.dart';
import '../models/transaction_entry.dart';
import '../state/ledger_controller.dart';
import '../theme/ledger_painters.dart';
import '../theme/ledger_theme.dart';
import '../widgets/khata_logo.dart';
import '../widgets/treasure_banner_card.dart';

/// Settings page for Night Ledger theme, Daily Budget limit, PIN/Password/Biometric lock, and offline CSV backup.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _showBudgetDialog(BuildContext context) async {
    final controller = LedgerScope.of(context);
    final current = controller.dailyBudgetLimit;
    final textCtrl = TextEditingController(
      text: current != null ? current.toInt().toString() : '',
    );

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Daily Budget Limit (₹)'),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          decoration: const InputDecoration(
            prefixText: '₹ ',
            hintText: 'e.g., 500 (leave empty to turn off)',
          ),
        ),
        actions: [
          if (current != null)
            TextButton(
              onPressed: () async {
                await controller.setDailyBudgetLimit(null);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Clear Limit'),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final val = double.tryParse(textCtrl.text.trim());
              await controller.setDailyBudgetLimit(val);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    textCtrl.dispose();
  }

  Future<void> _showCredentialDialog(
    BuildContext context, {
    required AuthMode mode,
  }) async {
    final controller = LedgerScope.of(context);
    final firstCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(
            mode == AuthMode.pin4
                ? 'Set 4-Digit Ledger PIN'
                : 'Set Ledger Password',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: firstCtrl,
                obscureText: true,
                autofocus: true,
                keyboardType: mode == AuthMode.pin4
                    ? TextInputType.number
                    : TextInputType.text,
                maxLength: mode == AuthMode.pin4 ? 4 : null,
                inputFormatters: mode == AuthMode.pin4
                    ? [FilteringTextInputFormatter.digitsOnly]
                    : null,
                decoration: InputDecoration(
                  labelText: mode == AuthMode.pin4 ? '4-Digit PIN' : 'Password',
                ),
              ),
              TextField(
                controller: confirmCtrl,
                obscureText: true,
                keyboardType: mode == AuthMode.pin4
                    ? TextInputType.number
                    : TextInputType.text,
                maxLength: mode == AuthMode.pin4 ? 4 : null,
                inputFormatters: mode == AuthMode.pin4
                    ? [FilteringTextInputFormatter.digitsOnly]
                    : null,
                decoration: InputDecoration(
                  labelText: mode == AuthMode.pin4
                      ? 'Confirm PIN'
                      : 'Confirm Password',
                  errorText: errorMsg,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final a = firstCtrl.text.trim();
                final b = confirmCtrl.text.trim();
                if (mode == AuthMode.pin4 && !RegExp(r'^\d{4}$').hasMatch(a)) {
                  setState(() => errorMsg = 'PIN must be exactly 4 digits.');
                  return;
                }
                if (mode == AuthMode.password && a.length < 4) {
                  setState(() => errorMsg = 'Use at least 4 characters.');
                  return;
                }
                if (a != b) {
                  setState(() => errorMsg = 'Entries do not match.');
                  return;
                }
                await controller.updateSecuritySecret(a, mode: mode);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save Lock'),
            ),
          ],
        ),
      ),
    );
    firstCtrl.dispose();
    confirmCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = LedgerScope.of(context);
    final palette = LedgerTheme.paletteOf(context);

    return Scaffold(
      backgroundColor: palette.paper,
      body: CustomPaint(
        painter: RuledPaperPainter(palette: palette, lineSpacing: 56),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 32),
            children: [
              Row(
                children: [
                  const KhataLogo(size: 40, showShadow: false),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Notebook Settings',
                        style: LedgerTheme.handwritten(
                          color: palette.khataRed,
                          fontSize: 27,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '100% OFFLINE • NO CLOUD • SQLITE LOCAL',
                        style: LedgerTheme.typewriter(
                          color: palette.mutedInk,
                          fontSize: 10,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),

              _SettingsCard(
                title: 'PAPER & BUDGET',
                children: [
                  SwitchListTile(
                    key: const Key('night_ledger_switch'),
                    title: Text(
                      'Night Ledger (Dark Paper)',
                      style: LedgerTheme.inkBody(
                        color: palette.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Charcoal paper (#1E1D1B) with warm chalk ink',
                      style: LedgerTheme.inkBody(
                        color: palette.mutedInk,
                        fontSize: 12.5,
                      ),
                    ),
                    value: controller.isNightLedger,
                    onChanged: controller.toggleNightLedger,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('daily_budget_tile'),
                    leading: Icon(
                      Icons.speed_rounded,
                      color: palette.khataRed,
                    ),
                    title: Text(
                      'Daily Budget Limit',
                      style: LedgerTheme.inkBody(
                        color: palette.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      controller.dailyBudgetLimit != null
                          ? '${formatRupees(controller.dailyBudgetLimit!)} per day'
                          : 'Not set (tap to set a daily spending bar)',
                      style: LedgerTheme.inkBody(
                        color: palette.mutedInk,
                        fontSize: 12.5,
                      ),
                    ),
                    trailing: const Icon(Icons.edit_outlined, size: 18),
                    onTap: () => _showBudgetDialog(context),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              _SettingsCard(
                title: 'OFFLINE LOCK & SECURITY',
                children: [
                  SwitchListTile(
                    key: const Key('lock_enable_switch'),
                    title: Text(
                      'Enable Khata Lock',
                      style: LedgerTheme.inkBody(
                        color: palette.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      controller.authEnabled
                          ? 'Auto-locks when app moves to background'
                          : 'Ledger opens directly without PIN/password',
                      style: LedgerTheme.inkBody(
                        color: palette.mutedInk,
                        fontSize: 12.5,
                      ),
                    ),
                    value: controller.authEnabled,
                    onChanged: (val) async {
                      if (val) {
                        await _showCredentialDialog(
                          context,
                          mode: controller.authMode,
                        );
                      } else {
                        await controller.disableSecurityLock();
                      }
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.password_rounded, color: palette.khataRed),
                    title: Text(
                      'Lock Method',
                      style: LedgerTheme.inkBody(
                        color: palette.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      controller.authMode == AuthMode.pin4
                          ? '4-Digit Numeric PIN'
                          : 'Alphanumeric Password',
                      style: LedgerTheme.inkBody(
                        color: palette.mutedInk,
                        fontSize: 12.5,
                      ),
                    ),
                    trailing: SegmentedButton<AuthMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: AuthMode.pin4, label: Text('PIN')),
                        ButtonSegment(
                          value: AuthMode.password,
                          label: Text('Pass'),
                        ),
                      ],
                      selected: {controller.authMode},
                      onSelectionChanged: (sel) => _showCredentialDialog(
                        context,
                        mode: sel.first,
                      ),
                    ),
                  ),
                  if (controller.authEnabled) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.lock_reset_rounded, color: palette.khataRed),
                      title: Text(
                        controller.authMode == AuthMode.pin4
                            ? 'Change 4-Digit PIN'
                            : 'Change Password',
                        style: LedgerTheme.inkBody(
                          color: palette.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: () => _showCredentialDialog(
                        context,
                        mode: controller.authMode,
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: Text(
                        'Fingerprint / Biometric Unlock',
                        style: LedgerTheme.inkBody(
                          color: palette.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        controller.biometricAvailable
                            ? 'Unlock quickly using device biometrics'
                            : 'No enrolled biometrics detected on this device',
                        style: LedgerTheme.inkBody(
                          color: palette.mutedInk,
                          fontSize: 12.5,
                        ),
                      ),
                      value: controller.biometricEnabled,
                      onChanged: controller.biometricAvailable
                          ? controller.toggleBiometric
                          : null,
                    ),
                  ],
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('treasure_password_tile'),
                    leading: Icon(Icons.savings_outlined, color: palette.brassGold),
                    title: Text(
                      controller.treasureAuthEnabled
                          ? 'Change Treasure Password'
                          : 'Set Treasure Password',
                      style: LedgerTheme.inkBody(
                        color: palette.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      controller.treasureAuthEnabled
                          ? 'Protected with a separate Treasure credential'
                          : 'Set a separate password to inspect Treasure history',
                      style: LedgerTheme.inkBody(
                        color: palette.mutedInk,
                        fontSize: 12.5,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                    onTap: () => TreasureBannerCard.openPasswordSetup(
                      context,
                      controller,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              _SettingsCard(
                title: 'OFFLINE BACKUP',
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.table_chart_outlined,
                      color: palette.incomeInk,
                    ),
                    title: Text(
                      'Export All Entries to CSV',
                      style: LedgerTheme.inkBody(
                        color: palette.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'All ${controller.totalSavedEntries} entries saved offline on device • Tap to export .csv',
                      style: LedgerTheme.inkBody(
                        color: palette.mutedInk,
                        fontSize: 12.5,
                      ),
                    ),
                    onTap: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final file = await controller.exportAllToCsv();
                      messenger.showSnackBar(
                        SnackBar(content: Text('Exported CSV: ${file.path}')),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 36, bottom: 6),
          child: Text(
            title,
            style: LedgerTheme.typewriter(
              color: palette.mutedInk,
              fontSize: 11,
              letterSpacing: 1.1,
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.only(left: 28),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: palette.cardShadow,
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: palette.paperAlt,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: palette.brassGold.withValues(alpha: 0.4),
              ),
            ),
            child: Column(children: children),
          ),
        ),
      ],
    );
  }
}
