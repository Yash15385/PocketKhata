import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/app_settings.dart';
import '../models/transaction_entry.dart';
import '../models/treasure_models.dart';

/// Offline SQLite persistence layer for Pocket Khata.
class DatabaseHelper {
  DatabaseHelper({
    this.databaseFactoryOverride,
    this.databasePathOverride,
  });

  static final DatabaseHelper instance = DatabaseHelper();

  static const String _dbName = 'pocket_khata.db';
  static const int _dbVersion = 1;
  static const String tableTransactions = 'transactions';

  final DatabaseFactory? databaseFactoryOverride;
  final String? databasePathOverride;

  Database? _database;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    final factory = databaseFactoryOverride ?? databaseFactory;
    final String dbPath;
    if (databasePathOverride != null) {
      dbPath = databasePathOverride!;
    } else {
      final dir = await factory.getDatabasesPath();
      dbPath = p.join(dir, _dbName);
    }

    return factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onCreate: _onCreate,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableTransactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('expense', 'income')),
        note TEXT NOT NULL DEFAULT '',
        payment_tag TEXT NOT NULL DEFAULT 'Cash' CHECK(payment_tag IN ('UPI', 'Cash', 'Card')),
        date_str TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_transactions_date ON $tableTransactions(date_str, created_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_note ON $tableTransactions(note)',
    );
  }

  /// Inserts a new transaction and returns the stored row with its generated [id].
  Future<TransactionEntry> insertEntry(TransactionEntry entry) async {
    final db = await database;
    final id = await db.insert(
      tableTransactions,
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return entry.copyWith(id: id);
  }

  /// Updates an existing transaction by its [id].
  Future<int> updateEntry(TransactionEntry entry) async {
    if (entry.id == null) {
      throw ArgumentError('Cannot update TransactionEntry without an id.');
    }
    final db = await database;
    return db.update(
      tableTransactions,
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  /// Deletes a transaction by its [id].
  Future<int> deleteEntry(int id) async {
    final db = await database;
    return db.delete(
      tableTransactions,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Fetches all entries for a given `yyyy-MM-dd` date, newest first.
  Future<List<TransactionEntry>> getEntriesByDate(String dateStr) async {
    final db = await database;
    final rows = await db.query(
      tableTransactions,
      where: 'date_str = ?',
      whereArgs: [dateStr],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(TransactionEntry.fromMap).toList();
  }

  /// Computes total expense and total income for a specific date (`yyyy-MM-dd`).
  Future<LedgerTotals> getDailyTotals(String dateStr) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense,
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income
      FROM $tableTransactions
      WHERE date_str = ?
    ''', [dateStr]);

    if (rows.isEmpty) return LedgerTotals.zero;
    final row = rows.first;
    return LedgerTotals(
      totalExpense: (row['total_expense'] as num?)?.toDouble() ?? 0.0,
      totalIncome: (row['total_income'] as num?)?.toDouble() ?? 0.0,
    );
  }

  /// Computes total expense and total income for a prefix (`yyyy-MM` or `yyyy`).
  Future<LedgerTotals> getTotalsByDatePrefix(String prefix) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense,
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income
      FROM $tableTransactions
      WHERE date_str LIKE ?
    ''', ['$prefix%']);

    if (rows.isEmpty) return LedgerTotals.zero;
    final row = rows.first;
    return LedgerTotals(
      totalExpense: (row['total_expense'] as num?)?.toDouble() ?? 0.0,
      totalIncome: (row['total_income'] as num?)?.toDouble() ?? 0.0,
    );
  }

  /// Computes total expense and total income for an inclusive `[startDateStr, endDateStr]` range.
  Future<LedgerTotals> getTotalsInDateRange(
    String startDateStr,
    String endDateStr,
  ) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense,
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income
      FROM $tableTransactions
      WHERE date_str >= ? AND date_str <= ?
    ''', [startDateStr, endDateStr]);

    if (rows.isEmpty) return LedgerTotals.zero;
    final row = rows.first;
    return LedgerTotals(
      totalExpense: (row['total_expense'] as num?)?.toDouble() ?? 0.0,
      totalIncome: (row['total_income'] as num?)?.toDouble() ?? 0.0,
    );
  }

  /// Returns entry count and payment-tag expense totals across `[startDateStr, endDateStr]`.
  Future<ReportStats> getReportStatsInDateRange(
    String startDateStr,
    String endDateStr,
  ) async {
    final db = await database;
    final countRows = await db.rawQuery('''
      SELECT COUNT(*) AS cnt
      FROM $tableTransactions
      WHERE date_str >= ? AND date_str <= ?
    ''', [startDateStr, endDateStr]);
    final entryCount = (countRows.first['cnt'] as num?)?.toInt() ?? 0;

    final tagRows = await db.rawQuery('''
      SELECT payment_tag, COALESCE(SUM(amount), 0) AS total
      FROM $tableTransactions
      WHERE date_str >= ? AND date_str <= ? AND type = 'expense'
      GROUP BY payment_tag
    ''', [startDateStr, endDateStr]);

    final byTag = <PaymentTag, double>{};
    for (final row in tagRows) {
      final tag = PaymentTag.fromDb((row['payment_tag'] as String?) ?? 'Cash');
      byTag[tag] = (row['total'] as num?)?.toDouble() ?? 0.0;
    }
    return ReportStats(entryCount: entryCount, expenseByTag: byTag);
  }

  /// Total number of saved transactions in the local SQLite database.
  Future<int> getTotalEntryCount() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM $tableTransactions',
    );
    return (rows.first['cnt'] as num?)?.toInt() ?? 0;
  }

  /// Returns daily buckets for the last [days] ending at [anchorDate] (inclusive).
  Future<List<ChartBucket>> getRecentDailySeries(
    DateTime anchorDate, {
    int days = 7,
  }) {
    final start = DateTime(anchorDate.year, anchorDate.month, anchorDate.day)
        .subtract(Duration(days: days - 1));
    return _getDailyBucketsInRange(
      start,
      days: days,
      labelFormat: DateFormat('d MMM'),
    );
  }

  /// Returns 7 daily buckets (Mon..Sun) starting at [weekStart].
  Future<List<ChartBucket>> getWeeklyDailySeries(DateTime weekStart) {
    final start = DateTime(weekStart.year, weekStart.month, weekStart.day);
    return _getDailyBucketsInRange(
      start,
      days: 7,
      labelFormat: DateFormat('EEE'),
    );
  }

  Future<List<ChartBucket>> _getDailyBucketsInRange(
    DateTime start, {
    required int days,
    required DateFormat labelFormat,
  }) async {
    final end = start.add(Duration(days: days - 1));
    final startKey = formatDateKey(start);
    final endKey = formatDateKey(end);

    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        date_str,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense,
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income
      FROM $tableTransactions
      WHERE date_str >= ? AND date_str <= ?
      GROUP BY date_str
    ''', [startKey, endKey]);

    final byDate = <String, LedgerTotals>{};
    for (final row in rows) {
      byDate[row['date_str'] as String] = LedgerTotals(
        totalExpense: (row['total_expense'] as num?)?.toDouble() ?? 0.0,
        totalIncome: (row['total_income'] as num?)?.toDouble() ?? 0.0,
      );
    }

    final tooltipFmt = DateFormat('EEE, d MMM yyyy');
    return List.generate(days, (i) {
      final day = start.add(Duration(days: i));
      final key = formatDateKey(day);
      final totals = byDate[key] ?? LedgerTotals.zero;
      return ChartBucket(
        label: labelFormat.format(day),
        tooltipLabel: tooltipFmt.format(day),
        expense: totals.totalExpense,
        income: totals.totalIncome,
      );
    });
  }

  /// Returns a bucket for every day of [year]/[month].
  Future<List<ChartBucket>> getMonthlyDailySeries(int year, int month) async {
    final prefix =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
    final daysInMonth = DateTime(year, month + 1, 0).day;

    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        date_str,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense,
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income
      FROM $tableTransactions
      WHERE date_str LIKE ?
      GROUP BY date_str
    ''', ['$prefix-%']);

    final byDate = <String, LedgerTotals>{};
    for (final row in rows) {
      byDate[row['date_str'] as String] = LedgerTotals(
        totalExpense: (row['total_expense'] as num?)?.toDouble() ?? 0.0,
        totalIncome: (row['total_income'] as num?)?.toDouble() ?? 0.0,
      );
    }

    final monthName = DateFormat('MMM').format(DateTime(year, month, 1));
    return List.generate(daysInMonth, (i) {
      final day = i + 1;
      final key = '$prefix-${day.toString().padLeft(2, '0')}';
      final totals = byDate[key] ?? LedgerTotals.zero;
      return ChartBucket(
        label: '$day',
        tooltipLabel: '$day $monthName $year',
        expense: totals.totalExpense,
        income: totals.totalIncome,
      );
    });
  }

  /// Returns 12 monthly buckets (Jan..Dec) for [year].
  Future<List<ChartBucket>> getYearlyMonthlySeries(int year) async {
    final prefix = year.toString().padLeft(4, '0');
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        SUBSTR(date_str, 1, 7) AS month_key,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense,
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income
      FROM $tableTransactions
      WHERE date_str LIKE ?
      GROUP BY month_key
    ''', ['$prefix-%']);

    final byMonth = <String, LedgerTotals>{};
    for (final row in rows) {
      byMonth[row['month_key'] as String] = LedgerTotals(
        totalExpense: (row['total_expense'] as num?)?.toDouble() ?? 0.0,
        totalIncome: (row['total_income'] as num?)?.toDouble() ?? 0.0,
      );
    }

    return List.generate(12, (i) {
      final month = i + 1;
      final key = '$prefix-${month.toString().padLeft(2, '0')}';
      final totals = byMonth[key] ?? LedgerTotals.zero;
      final date = DateTime(year, month, 1);
      return ChartBucket(
        label: DateFormat('MMM').format(date),
        tooltipLabel: DateFormat('MMMM yyyy').format(date),
        expense: totals.totalExpense,
        income: totals.totalIncome,
      );
    });
  }

  /// Returns the top [limit] most frequently used non-empty notes.
  Future<List<String>> getTopFrequentNotes({int limit = 5}) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT TRIM(note) AS clean_note, COUNT(*) AS freq, MAX(updated_at) AS latest
      FROM $tableTransactions
      WHERE TRIM(note) != ''
      GROUP BY LOWER(TRIM(note))
      ORDER BY freq DESC, latest DESC
      LIMIT ?
    ''', [limit]);

    return rows
        .map((r) => (r['clean_note'] as String?) ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }

  /// Searches past entries matching keywords in note, payment tag, date, or amount.
  Future<List<TransactionEntry>> searchEntries(String query) async {
    final db = await database;
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      final rows = await db.query(
        tableTransactions,
        orderBy: 'date_str DESC, created_at DESC, id DESC',
        limit: 200,
      );
      return rows.map(TransactionEntry.fromMap).toList();
    }

    final likePattern = '%$trimmed%';
    final rows = await db.rawQuery('''
      SELECT * FROM $tableTransactions
      WHERE note LIKE ? COLLATE NOCASE
         OR payment_tag LIKE ? COLLATE NOCASE
         OR date_str LIKE ?
         OR CAST(amount AS TEXT) LIKE ?
      ORDER BY date_str DESC, created_at DESC, id DESC
      LIMIT 300
    ''', [likePattern, likePattern, likePattern, likePattern]);
    return rows.map(TransactionEntry.fromMap).toList();
  }

  /// Returns every transaction ordered chronologically for CSV export.
  Future<List<TransactionEntry>> getAllEntries() async {
    final db = await database;
    final rows = await db.query(
      tableTransactions,
      orderBy: 'date_str ASC, created_at ASC, id ASC',
    );
    return rows.map(TransactionEntry.fromMap).toList();
  }

  /// Returns cumulative leftover (income - expense) across all days strictly before [dateStr].
  Future<double> getTreasureBalanceBefore(String dateStr) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT COALESCE(
        SUM(CASE WHEN type = 'income' THEN amount ELSE -amount END),
        0
      ) AS treasure_total
      FROM $tableTransactions
      WHERE date_str < ?
    ''', [dateStr]);
    if (rows.isEmpty) return 0.0;
    return (rows.first['treasure_total'] as num?)?.toDouble() ?? 0.0;
  }

  /// Returns day-by-day income/expense/net leftover records strictly before [dateStr], newest first.
  Future<List<DailyTreasureRecord>> getDailyTreasureHistoryBefore(
    String dateStr,
  ) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        date_str,
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense
      FROM $tableTransactions
      WHERE date_str < ?
      GROUP BY date_str
      ORDER BY date_str DESC
      LIMIT 180
    ''', [dateStr]);

    return rows
        .map(
          (row) => DailyTreasureRecord(
            dateStr: row['date_str'] as String,
            income: (row['total_income'] as num?)?.toDouble() ?? 0.0,
            expense: (row['total_expense'] as num?)?.toDouble() ?? 0.0,
          ),
        )
        .toList();
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
