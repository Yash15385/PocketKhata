import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../data/csv_exporter.dart';
import '../data/database_helper.dart';
import '../data/security_service.dart';
import '../models/app_settings.dart';
import '../models/transaction_entry.dart';

/// Central offline state controller for Pocket Khata.
class LedgerController extends ChangeNotifier {
  LedgerController({
    DatabaseHelper? db,
    SecurityService? security,
    DateTime? initialDate,
  })  : _db = db ?? DatabaseHelper.instance,
        _security = security ?? SecurityService(),
        _selectedDate = _stripTime(initialDate ?? DateTime.now()),
        _summaryYear = (initialDate ?? DateTime.now()).year,
        _summaryMonth = (initialDate ?? DateTime.now()).month;

  final DatabaseHelper _db;
  final SecurityService _security;

  bool _isInitialized = false;
  bool _isLocked = false;
  bool _isFirstLaunch = true;
  bool _authEnabled = false;
  AuthMode _authMode = AuthMode.pin4;
  bool _biometricEnabled = false;
  bool _biometricAvailable = false;
  bool _isNightLedger = false;
  double? _dailyBudgetLimit;
  bool _suppressAutoLock = false;

  DateTime _selectedDate;
  List<TransactionEntry> _dayEntries = const [];
  LedgerTotals _dayTotals = LedgerTotals.zero;
  List<String> _frequentNotes = const [];

  SummaryPeriod _summaryPeriod = SummaryPeriod.monthly;
  int _summaryYear;
  int _summaryMonth;
  List<ChartBucket> _chartBuckets = const [];
  LedgerTotals _summaryTotals = LedgerTotals.zero;

  String _searchQuery = '';
  List<TransactionEntry> _searchResults = const [];

  bool get isInitialized => _isInitialized;
  bool get isLocked => _isLocked;
  bool get isFirstLaunch => _isFirstLaunch;
  bool get authEnabled => _authEnabled;
  AuthMode get authMode => _authMode;
  bool get biometricEnabled => _biometricEnabled;
  bool get biometricAvailable => _biometricAvailable;
  bool get isNightLedger => _isNightLedger;
  double? get dailyBudgetLimit => _dailyBudgetLimit;

  DateTime get selectedDate => _selectedDate;
  String get selectedDateKey => formatDateKey(_selectedDate);
  List<TransactionEntry> get dayEntries => _dayEntries;
  LedgerTotals get dayTotals => _dayTotals;
  List<String> get frequentNotes => _frequentNotes;

  SummaryPeriod get summaryPeriod => _summaryPeriod;
  int get summaryYear => _summaryYear;
  int get summaryMonth => _summaryMonth;
  List<ChartBucket> get chartBuckets => _chartBuckets;
  LedgerTotals get summaryTotals => _summaryTotals;

  String get searchQuery => _searchQuery;
  List<TransactionEntry> get searchResults => _searchResults;

  SecurityService get securityService => _security;

  static DateTime _stripTime(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Loads preferences, lock state, and initial day's ledger data.
  Future<void> initialize() async {
    final onboardingDone = await _security.isOnboardingCompleted();
    _authEnabled = await _security.isAuthEnabled();
    _authMode = await _security.getAuthMode();
    _biometricEnabled = await _security.isBiometricEnabled();
    _biometricAvailable = await _security.isBiometricAvailable();
    _isNightLedger = await _security.isNightLedger();
    _dailyBudgetLimit = await _security.getDailyBudgetLimit();

    _isFirstLaunch = !onboardingDone;
    _isLocked = _isFirstLaunch || _authEnabled;

    await Future.wait([
      _refreshDayData(),
      _refreshFrequentNotes(),
      _refreshSummaryData(),
      _refreshSearchResults(),
    ]);

    _isInitialized = true;
    notifyListeners();
  }

  /// Engages the lock screen immediately when requested or on backgrounding.
  void lockNow() {
    if (!_authEnabled) return;
    if (!_isLocked) {
      _isLocked = true;
      notifyListeners();
    }
  }

  /// Called by lifecycle observer when app transitions to background/inactive.
  void handleAppBackgrounded() {
    if (_suppressAutoLock || !_authEnabled) return;
    lockNow();
  }

  Future<bool> unlockWithSecret(String secret) async {
    final ok = await _security.verifySecret(secret);
    if (ok) {
      _isLocked = false;
      _isFirstLaunch = false;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> unlockWithBiometrics() async {
    if (!_biometricEnabled || !_biometricAvailable) return false;
    _suppressAutoLock = true;
    try {
      final ok = await _security.authenticateWithBiometrics();
      if (ok) {
        _isLocked = false;
        _isFirstLaunch = false;
        notifyListeners();
      }
      return ok;
    } finally {
      _suppressAutoLock = false;
    }
  }

  Future<void> completeInitialSetupWithSecret(
    String secret, {
    required AuthMode mode,
  }) async {
    await _security.setSecret(secret, mode: mode);
    _authEnabled = true;
    _authMode = mode;
    _isFirstLaunch = false;
    _isLocked = false;
    notifyListeners();
  }

  Future<void> skipInitialSetup() async {
    await _security.skipInitialSetup();
    _authEnabled = false;
    _biometricEnabled = false;
    _isFirstLaunch = false;
    _isLocked = false;
    notifyListeners();
  }

  Future<void> updateSecuritySecret(
    String secret, {
    required AuthMode mode,
  }) async {
    await _security.setSecret(secret, mode: mode);
    _authEnabled = true;
    _authMode = mode;
    _isFirstLaunch = false;
    notifyListeners();
  }

  Future<void> disableSecurityLock() async {
    await _security.disableAuth();
    _authEnabled = false;
    _biometricEnabled = false;
    _isLocked = false;
    notifyListeners();
  }

  Future<void> toggleBiometric(bool enabled) async {
    if (enabled && !_authEnabled) return;
    await _security.setBiometricEnabled(enabled);
    _biometricEnabled = enabled;
    notifyListeners();
  }

  Future<void> toggleNightLedger(bool enabled) async {
    await _security.setNightLedger(enabled);
    _isNightLedger = enabled;
    notifyListeners();
  }

  Future<void> setDailyBudgetLimit(double? limit) async {
    await _security.setDailyBudgetLimit(limit);
    _dailyBudgetLimit = (limit != null && limit > 0) ? limit : null;
    notifyListeners();
  }

  Future<void> selectDate(DateTime date) async {
    _selectedDate = _stripTime(date);
    await _refreshDayData();
    notifyListeners();
  }

  Future<void> previousDay() =>
      selectDate(_selectedDate.subtract(const Duration(days: 1)));

  Future<void> nextDay() =>
      selectDate(_selectedDate.add(const Duration(days: 1)));

  Future<void> addEntry({
    required double amount,
    required EntryType type,
    required String note,
    required PaymentTag paymentTag,
    required DateTime date,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final entry = TransactionEntry(
      amount: amount,
      type: type,
      note: note.trim(),
      paymentTag: paymentTag,
      dateStr: formatDateKey(_stripTime(date)),
      createdAt: now,
      updatedAt: now,
    );
    await _db.insertEntry(entry);
    _selectedDate = _stripTime(date);
    await _refreshAllViews();
  }

  Future<void> updateEntry(TransactionEntry updated) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.updateEntry(updated.copyWith(updatedAt: now));
    await _refreshAllViews();
  }

  Future<void> deleteEntry(TransactionEntry entry) async {
    if (entry.id == null) return;
    await _db.deleteEntry(entry.id!);
    await _refreshAllViews();
  }

  Future<void> restoreDeletedEntry(TransactionEntry entry) async {
    await _db.insertEntry(entry);
    await _refreshAllViews();
  }

  Future<void> setSummaryPeriod(SummaryPeriod period) async {
    _summaryPeriod = period;
    await _refreshSummaryData();
    notifyListeners();
  }

  Future<void> stepSummaryWindow(int delta) async {
    if (_summaryPeriod == SummaryPeriod.monthly) {
      final shifted = DateTime(_summaryYear, _summaryMonth + delta, 1);
      _summaryYear = shifted.year;
      _summaryMonth = shifted.month;
    } else if (_summaryPeriod == SummaryPeriod.yearly) {
      _summaryYear += delta;
    } else {
      _selectedDate = _selectedDate.add(Duration(days: delta * 7));
      await _refreshDayData();
    }
    await _refreshSummaryData();
    notifyListeners();
  }

  Future<void> updateSearchQuery(String query) async {
    _searchQuery = query;
    await _refreshSearchResults();
    notifyListeners();
  }

  Future<File> exportAllToCsv({
    Directory? directoryOverride,
    bool share = true,
  }) async {
    final entries = await _db.getAllEntries();
    return CsvExporter.exportEntriesToCsv(
      entries,
      directoryOverride: directoryOverride,
      share: share,
    );
  }

  Future<void> _refreshAllViews() async {
    await Future.wait([
      _refreshDayData(),
      _refreshFrequentNotes(),
      _refreshSummaryData(),
      _refreshSearchResults(),
    ]);
    notifyListeners();
  }

  Future<void> _refreshDayData() async {
    final key = selectedDateKey;
    _dayEntries = await _db.getEntriesByDate(key);
    _dayTotals = await _db.getDailyTotals(key);
  }

  Future<void> _refreshFrequentNotes() async {
    _frequentNotes = await _db.getTopFrequentNotes(limit: 5);
  }

  Future<void> _refreshSummaryData() async {
    switch (_summaryPeriod) {
      case SummaryPeriod.daily:
        _chartBuckets = await _db.getRecentDailySeries(_selectedDate, days: 7);
        double exp = 0;
        double inc = 0;
        for (final b in _chartBuckets) {
          exp += b.expense;
          inc += b.income;
        }
        _summaryTotals = LedgerTotals(totalExpense: exp, totalIncome: inc);
      case SummaryPeriod.monthly:
        _chartBuckets =
            await _db.getMonthlyDailySeries(_summaryYear, _summaryMonth);
        final prefix =
            '${_summaryYear.toString().padLeft(4, '0')}-${_summaryMonth.toString().padLeft(2, '0')}';
        _summaryTotals = await _db.getTotalsByDatePrefix(prefix);
      case SummaryPeriod.yearly:
        _chartBuckets = await _db.getYearlyMonthlySeries(_summaryYear);
        _summaryTotals =
            await _db.getTotalsByDatePrefix(_summaryYear.toString().padLeft(4, '0'));
    }
  }

  Future<void> _refreshSearchResults() async {
    _searchResults = await _db.searchEntries(_searchQuery);
  }
}

/// InheritedNotifier scope providing [LedgerController] across the widget tree.
class LedgerScope extends InheritedNotifier<LedgerController> {
  const LedgerScope({
    super.key,
    required LedgerController controller,
    required super.child,
  }) : super(notifier: controller);

  static LedgerController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LedgerScope>();
    assert(scope != null, 'LedgerScope not found in widget tree.');
    return scope!.notifier!;
  }
}
