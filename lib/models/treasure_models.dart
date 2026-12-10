import 'transaction_entry.dart';

/// Funding source for an expense entry on a given day.
enum ExpenseFundingSource {
  today,
  treasure,
  mixed;

  String get tagLabel {
    switch (this) {
      case ExpenseFundingSource.today:
        return 'Today';
      case ExpenseFundingSource.treasure:
        return 'Treasure';
      case ExpenseFundingSource.mixed:
        return 'Today + Treasure';
    }
  }
}

/// Allocation breakdown for a single expense entry.
class ExpenseAllocation {
  const ExpenseAllocation({
    required this.source,
    required this.fromToday,
    required this.fromTreasure,
  });

  final ExpenseFundingSource source;
  final double fromToday;
  final double fromTreasure;

  String get tagLabel => source.tagLabel;
}

/// Result of computing today's expense funding allocations.
class DayAllocationSummary {
  const DayAllocationSummary({
    required this.allocationsByEntryId,
    required this.todayRemaining,
    required this.spentFromToday,
    required this.spentFromTreasure,
  });

  final Map<int, ExpenseAllocation> allocationsByEntryId;
  final double todayRemaining;
  final double spentFromToday;
  final double spentFromTreasure;
}

/// Historical day summary for the Treasure Vault breakdown.
class DailyTreasureRecord {
  const DailyTreasureRecord({
    required this.dateStr,
    required this.income,
    required this.expense,
  });

  final String dateStr;
  final double income;
  final double expense;

  double get netContribution => income - expense;
}

/// Allocates a day's expenses chronologically against the money received that day.
/// Expenses covered by today's money are tagged `Today`; once today's money
/// reaches zero, subsequent expenses are tagged `Treasure` (or `Today + Treasure`
/// if a single expense exhausts the remainder and dips into Treasure).
DayAllocationSummary computeDayExpenseAllocations(
  List<TransactionEntry> dayEntries,
) {
  double totalIncomeToday = 0;
  final expenses = <TransactionEntry>[];

  for (final entry in dayEntries) {
    if (entry.type == EntryType.income) {
      totalIncomeToday += entry.amount;
    } else {
      expenses.add(entry);
    }
  }

  // Allocate in chronological order (oldest expense first).
  expenses.sort((a, b) {
    final timeCmp = a.createdAt.compareTo(b.createdAt);
    if (timeCmp != 0) return timeCmp;
    return (a.id ?? 0).compareTo(b.id ?? 0);
  });

  double remainingToday = totalIncomeToday;
  double spentFromToday = 0;
  double spentFromTreasure = 0;
  final map = <int, ExpenseAllocation>{};

  for (final exp in expenses) {
    final key = exp.id ?? exp.createdAt;
    if (remainingToday >= exp.amount) {
      remainingToday -= exp.amount;
      spentFromToday += exp.amount;
      map[key] = ExpenseAllocation(
        source: ExpenseFundingSource.today,
        fromToday: exp.amount,
        fromTreasure: 0,
      );
    } else if (remainingToday > 0.0001) {
      final fromToday = remainingToday;
      final fromTreasure = exp.amount - remainingToday;
      remainingToday = 0;
      spentFromToday += fromToday;
      spentFromTreasure += fromTreasure;
      map[key] = ExpenseAllocation(
        source: ExpenseFundingSource.mixed,
        fromToday: fromToday,
        fromTreasure: fromTreasure,
      );
    } else {
      spentFromTreasure += exp.amount;
      map[key] = ExpenseAllocation(
        source: ExpenseFundingSource.treasure,
        fromToday: 0,
        fromTreasure: exp.amount,
      );
    }
  }

  return DayAllocationSummary(
    allocationsByEntryId: map,
    todayRemaining: remainingToday,
    spentFromToday: spentFromToday,
    spentFromTreasure: spentFromTreasure,
  );
}
