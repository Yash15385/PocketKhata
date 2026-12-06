import 'package:flutter_test/flutter_test.dart';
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
}
