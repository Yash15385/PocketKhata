import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_khata/models/transaction_entry.dart';
import 'package:pocket_khata/models/treasure_models.dart';

void main() {
  TransactionEntry makeEntry({
    required int id,
    required double amount,
    required EntryType type,
    required int createdAt,
  }) {
    return TransactionEntry(
      id: id,
      amount: amount,
      type: type,
      note: 'Item $id',
      paymentTag: PaymentTag.cash,
      dateStr: '2026-12-06',
      createdAt: createdAt,
      updatedAt: createdAt,
    );
  }

  test('tags Today expenses until today money hits zero, then tags Treasure',
      () {
    final entries = [
      // Got ₹50 today
      makeEntry(id: 1, amount: 50, type: EntryType.income, createdAt: 100),
      // First spend ₹30 -> Today (₹20 left)
      makeEntry(id: 2, amount: 30, type: EntryType.expense, createdAt: 200),
      // Second spend ₹20 -> Today (₹0 left)
      makeEntry(id: 3, amount: 20, type: EntryType.expense, createdAt: 300),
      // Third spend ₹25 -> Treasure
      makeEntry(id: 4, amount: 25, type: EntryType.expense, createdAt: 400),
    ];

    final summary = computeDayExpenseAllocations(entries);
    expect(summary.todayRemaining, 0);
    expect(summary.spentFromToday, 50);
    expect(summary.spentFromTreasure, 25);

    expect(summary.allocationsByEntryId[2]!.source, ExpenseFundingSource.today);
    expect(summary.allocationsByEntryId[2]!.tagLabel, 'Today');
    expect(summary.allocationsByEntryId[3]!.source, ExpenseFundingSource.today);
    expect(
      summary.allocationsByEntryId[4]!.source,
      ExpenseFundingSource.treasure,
    );
    expect(summary.allocationsByEntryId[4]!.tagLabel, 'Treasure');
  });

  test('tags Today + Treasure when a single expense exceeds remaining today money',
      () {
    final entries = [
      makeEntry(id: 1, amount: 50, type: EntryType.income, createdAt: 100),
      makeEntry(id: 2, amount: 30, type: EntryType.expense, createdAt: 200),
      makeEntry(id: 3, amount: 35, type: EntryType.expense, createdAt: 300),
      makeEntry(id: 4, amount: 10, type: EntryType.expense, createdAt: 400),
    ];

    final summary = computeDayExpenseAllocations(entries);
    expect(summary.todayRemaining, 0);
    expect(summary.spentFromToday, 50);
    expect(summary.spentFromTreasure, 25);

    expect(summary.allocationsByEntryId[2]!.tagLabel, 'Today');
    expect(summary.allocationsByEntryId[3]!.tagLabel, 'Today + Treasure');
    expect(summary.allocationsByEntryId[3]!.fromToday, 20);
    expect(summary.allocationsByEntryId[3]!.fromTreasure, 15);
    expect(summary.allocationsByEntryId[4]!.tagLabel, 'Treasure');
  });
}
