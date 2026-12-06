import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/transaction_entry.dart';

/// Offline CSV serializer and local file exporter for Pocket Khata.
class CsvExporter {
  const CsvExporter._();

  static final DateFormat _timestampFmt = DateFormat('yyyy-MM-dd HH:mm:ss');
  static final DateFormat _fileStampFmt = DateFormat('yyyyMMdd_HHmmss');

  /// Generates RFC-4180 compliant CSV text from [entries].
  static String buildCsvContent(List<TransactionEntry> entries) {
    final buffer = StringBuffer();
    buffer.writeln('ID,Date,Type,Payment Tag,Note,Amount (INR),Created At');

    for (final entry in entries) {
      final created = _timestampFmt.format(
        DateTime.fromMillisecondsSinceEpoch(entry.createdAt),
      );
      final amountStr = entry.amount.toStringAsFixed(2);
      final cells = [
        '${entry.id ?? ''}',
        entry.dateStr,
        entry.type.displayLabel,
        entry.paymentTag.label,
        entry.note,
        amountStr,
        created,
      ];
      buffer.writeln(cells.map(_escapeCsvCell).join(','));
    }
    return buffer.toString();
  }

  static String _escapeCsvCell(String value) {
    final needsQuotes = value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) return value;
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  /// Writes a `.csv` file locally and opens the OS share/save sheet when [share] is true.
  static Future<File> exportEntriesToCsv(
    List<TransactionEntry> entries, {
    Directory? directoryOverride,
    bool share = true,
    Future<void> Function(String path)? shareCallback,
  }) async {
    final targetDir =
        directoryOverride ?? await getApplicationDocumentsDirectory();
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final fileName = 'pocket_khata_${_fileStampFmt.format(DateTime.now())}.csv';
    final file = File(p.join(targetDir.path, fileName));
    final csvContent = buildCsvContent(entries);
    await file.writeAsString(csvContent, flush: true);

    if (share) {
      if (shareCallback != null) {
        await shareCallback(file.path);
      } else {
        await Share.shareXFiles(
          [XFile(file.path, mimeType: 'text/csv', name: fileName)],
          subject: 'Pocket Khata Expense Ledger Export',
        );
      }
    }

    return file;
  }
}
