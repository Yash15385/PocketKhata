import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_khata/data/csv_exporter.dart';
import 'package:pocket_khata/models/transaction_entry.dart';

void main() {
  test('builds RFC-4180 CSV with escaped commas/quotes and writes local file',
      () async {
    final entries = [
      const TransactionEntry(
        id: 1,
        amount: 45.5,
        type: EntryType.expense,
        note: 'Chai, samosa "special"',
        paymentTag: PaymentTag.upi,
        dateStr: '2026-12-06',
        createdAt: 1700000000000,
        updatedAt: 1700000000000,
      ),
      const TransactionEntry(
        id: 2,
        amount: 2000,
        type: EntryType.income,
        note: 'Client advance',
        paymentTag: PaymentTag.cash,
        dateStr: '2026-12-06',
        createdAt: 1700000005000,
        updatedAt: 1700000005000,
      ),
    ];

    final csv = CsvExporter.buildCsvContent(entries);
    expect(csv, contains('ID,Date,Type,Payment Tag,Note,Amount (INR),Created At'));
    expect(csv, contains('"Chai, samosa ""special"""'));
    expect(csv, contains('45.50'));
    expect(csv, contains('2000.00'));

    final tempDir = await Directory.systemTemp.createTemp('pocket_khata_csv_');
    try {
      String? sharedPath;
      final file = await CsvExporter.exportEntriesToCsv(
        entries,
        directoryOverride: tempDir,
        share: true,
        shareCallback: (path) async {
          sharedPath = path;
        },
      );

      expect(await file.exists(), isTrue);
      expect(sharedPath, equals(file.path));
      final diskContent = await file.readAsString();
      expect(diskContent, equals(csv));
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
