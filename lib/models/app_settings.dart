import 'transaction_entry.dart';

/// Lock credential mode.
enum AuthMode {
  pin4,
  password;

  String get storageValue => name;

  static AuthMode fromStorage(String? value) {
    return value == 'password' ? AuthMode.password : AuthMode.pin4;
  }
}

/// Time aggregation window for the Reports tab.
enum SummaryPeriod {
  daily,
  weekly,
  monthly,
  yearly;

  String get label {
    switch (this) {
      case SummaryPeriod.daily:
        return 'Daily';
      case SummaryPeriod.weekly:
        return 'Weekly';
      case SummaryPeriod.monthly:
        return 'Monthly';
      case SummaryPeriod.yearly:
        return 'Yearly';
    }
  }
}

/// Aggregated breakdown of entries and payment tags for a report window.
class ReportStats {
  const ReportStats({
    required this.entryCount,
    required this.expenseByTag,
  });

  static const ReportStats empty = ReportStats(
    entryCount: 0,
    expenseByTag: {},
  );

  final int entryCount;
  final Map<PaymentTag, double> expenseByTag;

  double expenseFor(PaymentTag tag) => expenseByTag[tag] ?? 0.0;
}

/// Aggregated Expense, Income, and Net Balance for a single scope.
class LedgerTotals {
  const LedgerTotals({
    required this.totalExpense,
    required this.totalIncome,
  });

  static const LedgerTotals zero = LedgerTotals(
    totalExpense: 0,
    totalIncome: 0,
  );

  final double totalExpense;
  final double totalIncome;

  double get netBalance => totalIncome - totalExpense;
}

/// Single bar group data point for the Expense vs Income chart.
class ChartBucket {
  const ChartBucket({
    required this.label,
    required this.tooltipLabel,
    required this.expense,
    required this.income,
  });

  final String label;
  final String tooltipLabel;
  final double expense;
  final double income;
}
