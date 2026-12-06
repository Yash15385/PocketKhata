import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_khata/data/database_helper.dart';
import 'package:pocket_khata/data/security_service.dart';
import 'package:pocket_khata/main.dart';
import 'package:pocket_khata/state/ledger_controller.dart';
import 'package:pocket_khata/theme/ledger_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeBiometricAdapter implements BiometricAdapter {
  @override
  Future<bool> authenticate({required String reason}) async => false;

  @override
  Future<bool> isBiometricAvailable() async => false;
}

void main() {
  sqfliteFfiInit();
  GoogleFonts.config.allowRuntimeFetching = false;

  Future<LedgerController> createInitializedController({
    DateTime? initialDate,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseHelper(
      databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      databasePathOverride: inMemoryDatabasePath,
    );
    final security = SecurityService(
      secretStore: MemorySecretStore(),
      biometricAdapter: _FakeBiometricAdapter(),
    );
    final controller = LedgerController(
      db: db,
      security: security,
      initialDate: initialDate ?? DateTime(2026, 12, 6),
    );
    await LedgerTheme.preloadFonts();
    await controller.initialize();
    return controller;
  }

  testWidgets('first-launch PIN setup, unlock, auto-lock, and entry CRUD',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = await tester.runAsync(createInitializedController);
    expect(controller, isNotNull);

    await tester.pumpWidget(PocketKhataApp(controller: controller!));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('lock_screen_logo')), findsOneWidget);
    expect(find.text('100% OFFLINE PERSONAL LEDGER'), findsOneWidget);
    expect(find.text('Create a 4-Digit Ledger PIN'), findsOneWidget);

    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Confirm Your 4-Digit PIN'), findsOneWidget);

    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('add_entry_fab')), findsOneWidget);
    expect(find.text('EXPENSE'), findsOneWidget);

    // Add a new Expense entry (₹125, UPI, "Chai & snacks")
    await tester.tap(find.byKey(const Key('add_entry_fab')));
    await tester.pumpAndSettle();

    final amountField = find.byType(TextField).first;
    await tester.enterText(amountField, '125');
    await tester.tap(find.text('UPI'));
    await tester.pump();

    final noteField = find.byType(TextField).last;
    await tester.enterText(noteField, 'Chai & snacks');
    await tester.tap(find.text('Ink This Entry'));
    await tester.pumpAndSettle();

    expect(find.text('Chai & snacks'), findsOneWidget);
    expect(find.text('UPI'), findsOneWidget);
    expect(find.text('-₹125'), findsWidgets);

    // Tap entry to edit amount to ₹150
    await tester.tap(find.text('Chai & snacks'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '150');
    await tester.tap(find.text('Update Entry'));
    await tester.pumpAndSettle();
    expect(find.text('-₹150'), findsWidgets);

    // Switch to previous day -> entry should not appear on Dec 5
    await tester.tap(find.byKey(const Key('prev_day_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Chai & snacks'), findsNothing);
    expect(find.text('Blank page for 05 Dec 2026'), findsOneWidget);

    // Switch back to Dec 6 -> entry reappears
    await tester.tap(find.byKey(const Key('next_day_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Chai & snacks'), findsOneWidget);

    // Navigate to Search tab & search for "Chai"
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('search_field')), 'Chai');
    await tester.pumpAndSettle();
    expect(find.text('Chai & snacks'), findsOneWidget);

    // Navigate to Summary tab
    await tester.tap(find.text('Summary'));
    await tester.pumpAndSettle();
    expect(find.text('Summary Sheet'), findsOneWidget);

    // Navigate to Settings tab & enable Night Ledger
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('night_ledger_switch')));
    await tester.pumpAndSettle();
    expect(controller.isNightLedger, isTrue);

    // Auto-lock when app moves to background and shows LockScreen on resume
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(controller.isLocked, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Enter 4-Digit PIN to Open Khata'), findsOneWidget);

    // Unlock again with 1234 -> opens back to Ledger Home
    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add_entry_fab')), findsOneWidget);

    // Swipe-to-delete the entry on Dec 6
    await tester.drag(find.text('Chai & snacks'), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Chai & snacks'), findsNothing);
  });

  testWidgets('skip initial PIN setup opens ledger directly', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = await tester.runAsync(createInitializedController);

    await tester.pumpWidget(PocketKhataApp(controller: controller!));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('add_entry_fab')), findsOneWidget);
    expect(controller.authEnabled, isFalse);
  });
}
