import 'package:material_ui/material_ui.dart';

import '../theme/ledger_theme.dart';

/// Four-slot brass-and-ink PIN indicator dots.
class PinDotsIndicator extends StatelessWidget {
  const PinDotsIndicator({
    super.key,
    required this.length,
    this.maxLength = 4,
    this.hasError = false,
  });

  final int length;
  final int maxLength;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(maxLength, (i) {
        final filled = i < length;
        final borderColor = hasError
            ? palette.expenseInk
            : filled
                ? palette.khataRed
                : palette.mutedInk.withValues(alpha: 0.55);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          margin: const EdgeInsets.symmetric(horizontal: 9),
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled
                ? (hasError ? palette.expenseInk : palette.khataRed)
                : Colors.transparent,
            border: Border.all(color: borderColor, width: 2),
          ),
        );
      }),
    );
  }
}

/// Tactile paper-and-brass 4-digit PIN keypad.
class PinKeypad extends StatelessWidget {
  const PinKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.showBiometric = false,
    this.onBiometricTap,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final bool showBiometric;
  final VoidCallback? onBiometricTap;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: row
                  .map(
                    (d) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: _KeyButton(
                        label: d,
                        onTap: () => onDigit(d),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: showBiometric && onBiometricTap != null
                  ? _ActionKeyButton(
                      icon: Icons.fingerprint_rounded,
                      tooltip: 'Unlock with Biometrics',
                      onTap: onBiometricTap!,
                    )
                  : const SizedBox(width: 68, height: 56),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: _KeyButton(
                label: '0',
                onTap: () => onDigit('0'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: _ActionKeyButton(
                icon: Icons.backspace_outlined,
                tooltip: 'Backspace',
                onTap: onBackspace,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    return Material(
      color: palette.paperAlt,
      elevation: 1.5,
      shadowColor: palette.cardShadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: palette.brassGold.withValues(alpha: 0.45),
          width: 1.2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          width: 68,
          height: 56,
          child: Center(
            child: Text(
              label,
              style: LedgerTheme.typewriter(
                color: palette.ink,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionKeyButton extends StatelessWidget {
  const _ActionKeyButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = LedgerTheme.paletteOf(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: palette.stampBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: palette.ruledLine,
            width: 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 68,
            height: 56,
            child: Center(
              child: Icon(icon, color: palette.khataRed, size: 24),
            ),
          ),
        ),
      ),
    );
  }
}
