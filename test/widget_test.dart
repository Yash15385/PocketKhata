import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_khata/data/database_helper.dart';
import 'package:pocket_khata/data/security_service.dart';
import 'package:pocket_khata/main.dart';
import 'package:pocket_khata/models/app_settings.dart';
import 'package:pocket_khata/models/transaction_entry.dart';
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

    expect(find.byKey(const Key('add_entry_fab')), findsNothing);
    expect(find.byKey(const Key('blank_ledger_tap_area')), findsOneWidget);
    expect(find.text('EXPENSE'), findsOneWidget);

    // Tap blank center of the ruled page to pop up Add Entry sheet
    await tester.tap(find.byKey(const Key('blank_ledger_tap_area')));
    await tester.pumpAndSettle();
    expect(find.text('Write Ledger Entry'), findsOneWidget);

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

    // Tapping blank area below existing entries also opens Write Ledger Entry
    await tester.tap(find.byKey(const Key('blank_ledger_tap_area')));
    await tester.pumpAndSettle();
    expect(find.text('Write Ledger Entry'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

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

    // Navigate to Reports tab and toggle Daily / Weekly / Monthly / Yearly
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Reports Sheet'), findsOneWidget);
    expect(find.text('Daily'), findsOneWidget);
    expect(find.text('Weekly'), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);
    expect(find.text('Yearly'), findsOneWidget);

    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly Breakdown'), findsOneWidget);

    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    expect(find.text('Monthly Breakdown'), findsOneWidget);

    await tester.tap(find.text('Yearly'));
    await tester.pumpAndSettle();
    expect(find.text('Yearly Breakdown'), findsOneWidget);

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
    expect(find.byKey(const Key('blank_ledger_tap_area')), findsOneWidget);

    // Tap entry -> use explicit Delete button in Edit sheet, then tap UNDO, then swipe-to-delete
    await tester.tap(find.text('Chai & snacks'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('delete_entry_btn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('delete_entry_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Chai & snacks'), findsNothing);

    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();
    expect(find.text('Chai & snacks'), findsOneWidget);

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

    expect(find.byKey(const Key('blank_ledger_tap_area')), findsOneWidget);
    expect(controller.authEnabled, isFalse);
  });

  testWidgets(
      'Treasure shows cumulative past leftovers, requires separate password, and tags Today vs Treasure',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = await tester.runAsync(() async {
      final c = await createInitializedController(
        initialDate: DateTime(2026, 12, 6),
      );
      await c.completeInitialSetupWithSecret('1234', mode: AuthMode.pin4);
      // Day before yesterday: +30 left
      await c.addEntry(
        amount: 100,
        type: EntryType.income,
        note: 'Pocket',
        paymentTag: PaymentTag.cash,
        date: DateTime(2026, 12, 4),
      );
      await c.addEntry(
        amount: 70,
        type: EntryType.expense,
        note: 'Snacks',
        paymentTag: PaymentTag.cash,
        date: DateTime(2026, 12, 4),
      );
      // Yesterday: +60 left
      await c.addEntry(
        amount: 150,
        type: EntryType.income,
        note: 'Allowance',
        paymentTag: PaymentTag.cash,
        date: DateTime(2026, 12, 5),
      );
      await c.addEntry(
        amount: 90,
        type: EntryType.expense,
        note: 'Lunch',
        paymentTag: PaymentTag.cash,
        date: DateTime(2026, 12, 5),
      );
      // Return to Dec 6 and lock before pumping widget
      await c.selectDate(DateTime(2026, 12, 6));
      c.lockNow();
      return c;
    });

    await tester.pumpWidget(PocketKhataApp(controller: controller!));
    await tester.pumpAndSettle();

    // Unlock app with main PIN 1234
    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // Treasure banner shows ₹90 (60 + 30)
    expect(find.byKey(const Key('treasure_total_text')), findsOneWidget);
    expect(find.text('₹90'), findsOneWidget);

    // Tap Treasure -> first-time setup requires a DIFFERENT password from app lock
    await tester.tap(find.byKey(const Key('treasure_banner_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Set Treasure Password'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('treasure_setup_field')),
      '1234',
    );
    await tester.enterText(
      find.byKey(const Key('treasure_confirm_field')),
      '1234',
    );
    await tester.tap(find.byKey(const Key('save_treasure_pw_btn')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Treasure password must be different from your app lock PIN/password.',
      ),
      findsOneWidget,
    );

    // Set distinct password 'gold99' -> opens Treasure Vault showing +₹60 & +₹30
    await tester.enterText(
      find.byKey(const Key('treasure_setup_field')),
      'gold99',
    );
    await tester.enterText(
      find.byKey(const Key('treasure_confirm_field')),
      'gold99',
    );
    await tester.tap(find.byKey(const Key('save_treasure_pw_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Treasure Vault'), findsOneWidget);
    expect(find.text('+₹60'), findsOneWidget);
    expect(find.text('+₹30'), findsOneWidget);

    // Close vault and tap Treasure again -> asks for Treasure password
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('treasure_banner_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Unlock Treasure'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('treasure_unlock_field')),
      'gold99',
    );
    await tester.tap(find.byKey(const Key('treasure_unlock_submit_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Treasure Vault'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // Got ₹50 today, spend ₹30 -> ₹20 left today adds into Treasure (₹90 + ₹20 = ₹110)
    await tester.runAsync(() async {
      await controller.addEntry(
        amount: 50,
        type: EntryType.income,
        note: 'Pocket Money',
        paymentTag: PaymentTag.cash,
        date: DateTime(2026, 12, 6),
      );
      await Future<void>.delayed(const Duration(milliseconds: 2));
      await controller.addEntry(
        amount: 30,
        type: EntryType.expense,
        note: 'Chai',
        paymentTag: PaymentTag.cash,
        date: DateTime(2026, 12, 6),
      );
    });
    await tester.pumpAndSettle();
    expect(find.text('₹110'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);

    // Spend ₹20 (today becomes ₹0 -> Treasure ₹90), then spend ₹15 -> Treasure (₹75)
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 2));
      await controller.addEntry(
        amount: 20,
        type: EntryType.expense,
        note: 'Bus',
        paymentTag: PaymentTag.cash,
        date: DateTime(2026, 12, 6),
      );
      await Future<void>.delayed(const Duration(milliseconds: 2));
      await controller.addEntry(
        amount: 15,
        type: EntryType.expense,
        note: 'Pen',
        paymentTag: PaymentTag.cash,
        date: DateTime(2026, 12, 6),
      );
    });
    await tester.pumpAndSettle();

    expect(find.text('₹75'), findsOneWidget);
    expect(find.text('Today'), findsNWidgets(2));
    expect(find.text('Treasure'), findsWidgets);
  });
}
