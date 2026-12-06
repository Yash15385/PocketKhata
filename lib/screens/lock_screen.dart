import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../state/ledger_controller.dart';
import '../theme/ledger_painters.dart';
import '../theme/ledger_theme.dart';
import '../widgets/pin_keypad.dart';

/// Notebook Cover & Brass Clasp lock screen handling both First-Time Setup and Unlock.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _pinInput = '';
  String? _firstSetupPin;
  AuthMode _setupMode = AuthMode.pin4;
  String? _errorText;
  bool _busy = false;
  bool _biometricPromptedOnce = false;

  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = LedgerScope.of(context);
    if (!controller.isFirstLaunch &&
        controller.biometricEnabled &&
        controller.biometricAvailable &&
        !_biometricPromptedOnce) {
      _biometricPromptedOnce = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _tryBiometric();
      });
    }
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    if (_busy) return;
    final controller = LedgerScope.of(context);
    setState(() => _busy = true);
    final ok = await controller.unlockWithBiometrics();
    if (mounted) {
      setState(() {
        _busy = false;
        if (!ok) {
          _errorText = 'Biometric check cancelled. Enter your PIN/password.';
        }
      });
    }
  }

  Future<void> _onDigit(String digit) async {
    if (_busy || _pinInput.length >= 4) return;
    setState(() {
      _pinInput += digit;
      _errorText = null;
    });
    if (_pinInput.length == 4) {
      await _submitFourDigitPin();
    }
  }

  void _onBackspace() {
    if (_busy || _pinInput.isEmpty) return;
    setState(() {
      _pinInput = _pinInput.substring(0, _pinInput.length - 1);
      _errorText = null;
    });
  }

  Future<void> _submitFourDigitPin() async {
    final controller = LedgerScope.of(context);
    setState(() => _busy = true);

    if (controller.isFirstLaunch) {
      if (_firstSetupPin == null) {
        setState(() {
          _firstSetupPin = _pinInput;
          _pinInput = '';
          _busy = false;
        });
        return;
      }
      if (_pinInput != _firstSetupPin) {
        setState(() {
          _firstSetupPin = null;
          _pinInput = '';
          _errorText = 'PINs did not match. Please try again.';
          _busy = false;
        });
        return;
      }
      await controller.completeInitialSetupWithSecret(
        _pinInput,
        mode: AuthMode.pin4,
      );
      if (mounted) setState(() => _busy = false);
      return;
    }

    final ok = await controller.unlockWithSecret(_pinInput);
    if (mounted) {
      setState(() {
        _busy = false;
        if (!ok) {
          _pinInput = '';
          _errorText = 'Incorrect PIN. Please try again.';
        }
      });
    }
  }

  Future<void> _submitPassword() async {
    final controller = LedgerScope.of(context);
    final secret = _passwordController.text.trim();
    if (secret.length < 4) {
      setState(() => _errorText = 'Enter at least 4 characters.');
      return;
    }

    setState(() {
      _busy = true;
      _errorText = null;
    });

    if (controller.isFirstLaunch) {
      final confirm = _confirmPasswordController.text.trim();
      if (secret != confirm) {
        setState(() {
          _busy = false;
          _errorText = 'Passwords do not match.';
        });
        return;
      }
      await controller.completeInitialSetupWithSecret(
        secret,
        mode: AuthMode.password,
      );
      if (mounted) setState(() => _busy = false);
      return;
    }

    final ok = await controller.unlockWithSecret(secret);
    if (mounted) {
      setState(() {
        _busy = false;
        if (!ok) {
          _passwordController.clear();
          _errorText = 'Incorrect password. Please try again.';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = LedgerScope.of(context);
    final palette = LedgerTheme.paletteOf(context);
    final isSetup = controller.isFirstLaunch;
    final activeMode = isSetup ? _setupMode : controller.authMode;

    final String promptTitle;
    if (isSetup) {
      if (activeMode == AuthMode.pin4) {
        promptTitle = _firstSetupPin == null
            ? 'Create a 4-Digit Ledger PIN'
            : 'Confirm Your 4-Digit PIN';
      } else {
        promptTitle = 'Create a Ledger Password';
      }
    } else {
      promptTitle = activeMode == AuthMode.pin4
          ? 'Enter 4-Digit PIN to Open Khata'
          : 'Enter Password to Open Khata';
    }

    return Scaffold(
      backgroundColor: palette.paper,
      body: SafeArea(
        child: Stack(
          children: [
            // Subtle red cloth spine strip on the left edge like a closed Khata cover
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 14,
              child: Container(
                color: palette.khataRedDark,
              ),
            ),
            // Brass clasp accent on the right edge
            Positioned(
              right: 0,
              top: MediaQuery.of(context).size.height * 0.34,
              child: Container(
                width: 18,
                height: 68,
                decoration: BoxDecoration(
                  color: palette.brassGold.withValues(alpha: 0.85),
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(8),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: palette.cardShadow,
                      blurRadius: 6,
                      offset: const Offset(-2, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 13,
                    color: palette.khataRedDark,
                  ),
                ),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/icon/lock_logo.png',
                        key: const Key('lock_screen_logo'),
                        height: 140,
                        fit: BoxFit.contain,
                        semanticLabel: 'Pocket Khata',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '100% OFFLINE PERSONAL LEDGER',
                        style: LedgerTheme.typewriter(
                          color: palette.mutedInk,
                          fontSize: 11,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Brass-clasp prompt card
                      CustomPaint(
                        painter: DashedFramePainter(
                          color: palette.brassGold.withValues(alpha: 0.55),
                          radius: 12,
                        ),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: palette.paperAlt.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Text(
                                promptTitle,
                                textAlign: TextAlign.center,
                                style: LedgerTheme.handwritten(
                                  color: palette.ink,
                                  fontSize: 20,
                                ),
                              ),
                              if (isSetup) ...[
                                const SizedBox(height: 8),
                                SegmentedButton<AuthMode>(
                                  segments: const [
                                    ButtonSegment(
                                      value: AuthMode.pin4,
                                      label: Text('4-Digit PIN'),
                                    ),
                                    ButtonSegment(
                                      value: AuthMode.password,
                                      label: Text('Password'),
                                    ),
                                  ],
                                  selected: {_setupMode},
                                  onSelectionChanged: (selection) {
                                    setState(() {
                                      _setupMode = selection.first;
                                      _pinInput = '';
                                      _firstSetupPin = null;
                                      _errorText = null;
                                    });
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      if (activeMode == AuthMode.pin4) ...[
                        PinDotsIndicator(
                          length: _pinInput.length,
                          hasError: _errorText != null,
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 22,
                          child: _errorText != null
                              ? Text(
                                  _errorText!,
                                  style: LedgerTheme.inkBody(
                                    color: palette.expenseInk,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(height: 10),
                        PinKeypad(
                          onDigit: _onDigit,
                          onBackspace: _onBackspace,
                          showBiometric: !isSetup &&
                              controller.biometricEnabled &&
                              controller.biometricAvailable,
                          onBiometricTap: _tryBiometric,
                        ),
                      ] else ...[
                        TextField(
                          controller: _passwordController,
                          obscureText: true,
                          style: LedgerTheme.inkBody(
                            color: palette.ink,
                            fontSize: 17,
                          ),
                          decoration: InputDecoration(
                            labelText: isSetup ? 'New Password' : 'Password',
                            filled: true,
                            fillColor: palette.paperAlt,
                            prefixIcon: Icon(
                              Icons.key_rounded,
                              color: palette.khataRed,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onSubmitted: (_) {
                            if (!isSetup) _submitPassword();
                          },
                        ),
                        if (isSetup) ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: _confirmPasswordController,
                            obscureText: true,
                            style: LedgerTheme.inkBody(
                              color: palette.ink,
                              fontSize: 17,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Confirm Password',
                              filled: true,
                              fillColor: palette.paperAlt,
                              prefixIcon: Icon(
                                Icons.check_circle_outline_rounded,
                                color: palette.khataRed,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onSubmitted: (_) => _submitPassword(),
                          ),
                        ],
                        if (_errorText != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _errorText!,
                            style: LedgerTheme.inkBody(
                              color: palette.expenseInk,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _busy ? null : _submitPassword,
                            icon: const Icon(Icons.lock_open_rounded),
                            label: Text(
                              isSetup ? 'Save & Open Ledger' : 'Unlock Ledger',
                              style: LedgerTheme.handwritten(
                                color: const Color(0xFFFAF6EE),
                                fontSize: 19,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: palette.khataRed,
                              foregroundColor: const Color(0xFFFAF6EE),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        if (!isSetup &&
                            controller.biometricEnabled &&
                            controller.biometricAvailable) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: _tryBiometric,
                            icon: const Icon(Icons.fingerprint_rounded),
                            label: const Text('Use Biometric Unlock'),
                          ),
                        ],
                      ],

                      if (isSetup) ...[
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => controller.skipInitialSetup(),
                          child: Text(
                            'Skip for now',
                            style: LedgerTheme.handwritten(
                              color: palette.mutedInk,
                              fontSize: 18,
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
