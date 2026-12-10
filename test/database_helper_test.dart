import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pocket_khata/data/database_helper.dart';
import 'package:pocket_khata/models/transaction_entry.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late DatabaseHelper db;

  setUp(() {
    db = DatabaseHelper(
      databaseFactoryOverride: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
  });

  tearDown(() async {
    await db.close();
  });

  TransactionEntry makeEntry({
    required double amount,
    EntryType type = EntryType.expense,
    String note = 'Chai',
    PaymentTag tag = PaymentTag.cash,
    String dateStr = '2026-12-06',
    int createdAt = 1000,
  }) {
    return TransactionEntry(
      amount: amount,
      type: type,
      note: note,
      paymentTag: tag,
      dateStr: dateStr,
      createdAt: createdAt,
      updatedAt: createdAt,
    );
  }

  test('inserts, reads day-wise entries, updates, and deletes', () async {
    final e1 = await db.insertEntry(
      makeEntry(amount: 40, note: 'Masala Chai', tag: PaymentTag.upi, createdAt: 1),
    );
    final e2 = await db.insertEntry(
      makeEntry(
        amount: 500,
        type: EntryType.income,
        note: 'Refund',
        tag: PaymentTag.card,
        createdAt: 2,
      ),
    );
    await db.insertEntry(
      makeEntry(amount: 120, note: 'Yesterday lunch', dateStr: '2026-12-05'),
    );

    final dayEntries = await db.getEntriesByDate('2026-12-06');
    expect(dayEntries.length, 2);
    expect(dayEntries.first.note, 'Refund'); // newest first

    final totals = await db.getDailyTotals('2026-12-06');
    expect(totals.totalExpense, 40);
    expect(totals.totalIncome, 500);
    expect(totals.netBalance, 460);

    // Update e1
    await db.updateEntry(e1.copyWith(amount: 60, note: 'Chai & Bun'));
    final updatedTotals = await db.getDailyTotals('2026-12-06');
    expect(updatedTotals.totalExpense, 60);
    expect(updatedTotals.netBalance, 440);

    // Delete e2
    await db.deleteEntry(e2.id!);
    final afterDelete = await db.getEntriesByDate('2026-12-06');
    expect(afterDelete.length, 1);
    expect(afterDelete.first.note, 'Chai & Bun');
  });

  test('computes top 5 frequent notes and real-time search', () async {
    for (int i = 0; i < 4; i++) {
      await db.insertEntry(makeEntry(amount: 20, note: 'Chai', createdAt: i));
    }
    for (int i = 0; i < 3; i++) {
      await db.insertEntry(makeEntry(amount: 60, note: 'Auto fare', createdAt: 10 + i));
    }
    for (int i = 0; i < 2; i++) {
      await db.insertEntry(makeEntry(amount: 150, note: 'Groceries', createdAt: 20 + i));
    }
    await db.insertEntry(makeEntry(amount: 99, note: 'Medicines', createdAt: 30));
    await db.insertEntry(makeEntry(amount: 250, note: 'Dinner', createdAt: 31));
    await db.insertEntry(makeEntry(amount: 10, note: 'Parking', createdAt: 32));

    final top5 = await db.getTopFrequentNotes(limit: 5);
    expect(top5.length, 5);
    expect(top5.first, 'Chai');
    expect(top5[1], 'Auto fare');
    expect(top5[2], 'Groceries');

    final byNote = await db.searchEntries('auto');
    expect(byNote.length, 3);

    final byAmount = await db.searchEntries('250');
    expect(byAmount.length, 1);
    expect(byAmount.first.note, 'Dinner');
  });

  test('aggregates monthly daily and yearly monthly chart series', () async {
    await db.insertEntry(
      makeEntry(amount: 300, type: EntryType.expense, dateStr: '2026-12-02'),
    );
    await db.insertEntry(
      makeEntry(amount: 1200, type: EntryType.income, dateStr: '2026-12-02'),
    );
    await db.insertEntry(
      makeEntry(amount: 450, type: EntryType.expense, dateStr: '2026-04-15'),
    );

    final decSeries = await db.getMonthlyDailySeries(2026, 12);
    expect(decSeries.length, 31);
    expect(decSeries[1].expense, 300); // Dec 2
    expect(decSeries[1].income, 1200);

    final yrSeries = await db.getYearlyMonthlySeries(2026);
    expect(yrSeries.length, 12);
    expect(yrSeries[3].expense, 450); // April
    expect(yrSeries[11].income, 1200); // December
  });

  test('computes cumulative Treasure leftover from previous days', () async {
    // Day before yesterday: got 100, spent 70 -> 30 left
    await db.insertEntry(
      makeEntry(amount: 100, type: EntryType.income, dateStr: '2026-12-04'),
    );
    await db.insertEntry(
      makeEntry(amount: 70, type: EntryType.expense, dateStr: '2026-12-04'),
    );
    // Yesterday: got 150, spent 90 -> 60 left
    await db.insertEntry(
      makeEntry(amount: 150, type: EntryType.income, dateStr: '2026-12-05'),
    );
    await db.insertEntry(
      makeEntry(amount: 90, type: EntryType.expense, dateStr: '2026-12-05'),
    );
    // Today (should not count into Treasure before today)
    await db.insertEntry(
      makeEntry(amount: 50, type: EntryType.income, dateStr: '2026-12-06'),
    );

    final treasure = await db.getTreasureBalanceBefore('2026-12-06');
    expect(treasure, 90.0);

    final history = await db.getDailyTreasureHistoryBefore('2026-12-06');
    expect(history.length, 2);
    expect(history[0].dateStr, '2026-12-05');
    expect(history[0].netContribution, 60.0);
    expect(history[1].dateStr, '2026-12-04');
    expect(history[1].netContribution, 30.0);
  });

  test('computes weekly series, range stats, and persists data across reopen',
      () async {
    await db.insertEntry(
      makeEntry(
        amount: 200,
        type: EntryType.expense,
        tag: PaymentTag.upi,
        dateStr: '2026-12-07',
      ),
    );
    await db.insertEntry(
      makeEntry(
        amount: 500,
        type: EntryType.income,
        tag: PaymentTag.cash,
        dateStr: '2026-12-09',
      ),
    );
    await db.insertEntry(
      makeEntry(
        amount: 100,
        type: EntryType.expense,
        tag: PaymentTag.card,
        dateStr: '2026-12-13',
      ),
    );

    final weekSeries = await db.getWeeklyDailySeries(DateTime(2026, 12, 7));
    expect(weekSeries.length, 7);
    expect(weekSeries[0].label, 'Mon');
    expect(weekSeries[0].expense, 200);
    expect(weekSeries[2].income, 500);
    expect(weekSeries[6].label, 'Sun');
    expect(weekSeries[6].expense, 100);

    final stats =
        await db.getReportStatsInDateRange('2026-12-07', '2026-12-13');
    expect(stats.entryCount, 3);
    expect(stats.expenseFor(PaymentTag.upi), 200);
    expect(stats.expenseFor(PaymentTag.card), 100);
    expect(await db.getTotalEntryCount(), 3);

    // Verify file-backed SQLite persistence across closing & reopening
    final tempDir = await Directory.systemTemp.createTemp('pocket_khata_db_');
    try {
      final dbFile = p.join(tempDir.path, 'persist_test.db');
      final diskDb1 = DatabaseHelper(
        databaseFactoryOverride: databaseFactoryFfi,
        databasePathOverride: dbFile,
      );
      await diskDb1.insertEntry(
        makeEntry(amount: 75, note: 'Saved Milk', dateStr: '2026-12-10'),
      );
      await diskDb1.close();

      final diskDb2 = DatabaseHelper(
        databaseFactoryOverride: databaseFactoryFfi,
        databasePathOverride: dbFile,
      );
      final restored = await diskDb2.getEntriesByDate('2026-12-10');
      expect(restored.length, 1);
      expect(restored.first.note, 'Saved Milk');
      expect(restored.first.amount, 75);
      await diskDb2.close();
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
