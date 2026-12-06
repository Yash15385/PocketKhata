/// Lock credential mode.
enum AuthMode {
  pin4,
  password;

  String get storageValue => name;

  static AuthMode fromStorage(String? value) {
    return value == 'password' ? AuthMode.password : AuthMode.pin4;
  }
}

/// Time aggregation window for the Summary tab.
enum SummaryPeriod {
  daily,
  monthly,
  yearly;

  String get label {
    switch (this) {
      case SummaryPeriod.daily:
        return 'Daily';
      case SummaryPeriod.monthly:
        return 'Monthly';
      case SummaryPeriod.yearly:
        return 'Yearly';
    }
  }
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
