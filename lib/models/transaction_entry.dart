import 'package:intl/intl.dart';

/// Transaction polarity in the ledger.
enum EntryType {
  expense,
  income;

  String get dbValue => name;

  String get displayLabel => this == EntryType.expense ? 'Expense' : 'Income';

  static EntryType fromDb(String value) {
    return value == 'income' ? EntryType.income : EntryType.expense;
  }
}

/// Payment instrument stamp displayed as an ink badge.
enum PaymentTag {
  upi,
  cash,
  card;

  String get label {
    switch (this) {
      case PaymentTag.upi:
        return 'UPI';
      case PaymentTag.cash:
        return 'Cash';
      case PaymentTag.card:
        return 'Card';
    }
  }

  static PaymentTag fromDb(String value) {
    switch (value.toLowerCase()) {
      case 'upi':
        return PaymentTag.upi;
      case 'card':
        return PaymentTag.card;
      case 'cash':
      default:
        return PaymentTag.cash;
    }
  }
}

/// A single row in the Pocket Khata SQLite ledger.
class TransactionEntry {
  const TransactionEntry({
    this.id,
    required this.amount,
    required this.type,
    required this.note,
    required this.paymentTag,
    required this.dateStr,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final double amount;
  final EntryType type;
  final String note;
  final PaymentTag paymentTag;

  /// Canonical ISO date string (`yyyy-MM-dd`) for exact day-wise filtering.
  final String dateStr;

  /// Epoch milliseconds.
  final int createdAt;
  final int updatedAt;

  DateTime get date => DateTime.parse(dateStr);

  TransactionEntry copyWith({
    int? id,
    double? amount,
    EntryType? type,
    String? note,
    PaymentTag? paymentTag,
    String? dateStr,
    int? createdAt,
    int? updatedAt,
  }) {
    return TransactionEntry(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      note: note ?? this.note,
      paymentTag: paymentTag ?? this.paymentTag,
      dateStr: dateStr ?? this.dateStr,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'amount': amount,
      'type': type.dbValue,
      'note': note,
      'payment_tag': paymentTag.label,
      'date_str': dateStr,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory TransactionEntry.fromMap(Map<String, Object?> map) {
    return TransactionEntry(
      id: map['id'] as int?,
      amount: (map['amount'] as num).toDouble(),
      type: EntryType.fromDb((map['type'] as String?) ?? 'expense'),
      note: (map['note'] as String?) ?? '',
      paymentTag: PaymentTag.fromDb((map['payment_tag'] as String?) ?? 'Cash'),
      dateStr: map['date_str'] as String,
      createdAt: (map['created_at'] as num).toInt(),
      updatedAt: (map['updated_at'] as num).toInt(),
    );
  }
}

/// Formats a [DateTime] into the canonical `yyyy-MM-dd` ledger date key.
String formatDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

final NumberFormat _indianWholeFormat = NumberFormat('#,##,##0', 'en_IN');
final NumberFormat _indianDecimalFormat = NumberFormat('#,##,##0.00', 'en_IN');

/// Formats an amount using Indian numbering (lakhs/crores), omitting `.00` for whole rupees.
String formatRupees(double amount, {bool includeSymbol = true}) {
  final isNegative = amount < 0;
  final absVal = amount.abs();
  final roundedTwo = (absVal * 100).round() / 100;
  final isWhole = (roundedTwo - roundedTwo.truncateToDouble()).abs() < 0.001;
  final formatted = isWhole
      ? _indianWholeFormat.format(roundedTwo.round())
      : _indianDecimalFormat.format(roundedTwo);
  final prefix = isNegative ? '-' : '';
  return includeSymbol ? '$prefix₹$formatted' : '$prefix$formatted';
}
