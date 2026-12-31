import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:prinvesta/models/finance_data.dart';
import 'package:prinvesta/services/excel_import_service.dart';
import 'package:prinvesta/services/export_service.dart';
import 'package:prinvesta/services/finance_service.dart';
import 'package:excel/excel.dart';

import '../helpers/fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('fr_FR'));
  final demo = File('../Gestion_Financiere_DEMO.xlsm');
  test(
    'le classeur démo existant conserve ses chiffres de référence',
    () async {
      final preview = ExcelImportService().preview(await demo.readAsBytes());
      expect(preview.errors, isEmpty, reason: preview.errors.join('\n'));
      expect(preview.data.transactions.length, 86);
      expect(preview.data.categories.length, 74);
      final s = const FinanceService().summarize(
        preview.data,
        DateTime(2026, 10),
      );
      expect(s.income, 765000);
      expect(s.expenses, 490500);
      expect(s.family, 75000);
      expect(s.donationDue, 4500);
      expect(s.cash, 445000);
      expect(s.available, 390000);
      expect(s.receivables, 30000);
      expect(s.debts, 50000);
      expect(s.netWorth, 555000);
    },
    skip: !demo.existsSync()
        ? 'Classeur de référence absent de cette copie du projet.'
        : false,
  );
  test('le classeur vide est importable', () async {
    final preview = ExcelImportService().preview(
      await File('../Gestion_Financiere.xlsm').readAsBytes(),
    );
    expect(preview.errors, isEmpty);
    expect(preview.data.transactions, isEmpty);
    expect(preview.data.categories.length, 74);
  }, skip: !File('../Gestion_Financiere.xlsm').existsSync());
  test('export XLSX lisible sans instantané technique caché', () {
    var data = fixture();
    data = data.copyWith(
      transactions: [operation(data, 'salary', OperationType.income, 300000)],
    );
    final bytes = ExportService().excel(data, DateTime(2026, 1));
    final book = Excel.decodeBytes(bytes);
    expect(
      book.tables.keys,
      containsAll([
        'Rapport',
        'Journal',
        'Par catégorie',
        'Comptes à la clôture',
      ]),
    );
    expect(book.tables.keys, isNot(contains('Prinvesta données')));
  });
  test('les cellules CSV potentiellement exécutables sont neutralisées', () {
    var data = fixture();
    final json = operation(data, 'salary', OperationType.income, 10000).toJson()
      ..['note'] = '=HYPERLINK("bad")';
    data = data.copyWith(transactions: [TransactionModel.fromJson(json)]);
    final csv = utf8.decode(ExportService().csv(data));
    expect(csv, contains("'=HYPERLINK"));
  });
  test('un fichier non OOXML est refusé', () {
    expect(
      () => ExcelImportService().preview(ExportService().csv(fixture())),
      throwsA(anything),
    );
  });
  test('un bilan PDF est généré', () async {
    final bytes = await ExportService().pdf(fixture(), DateTime(2026, 1));
    expect(ascii.decode(bytes.take(4).toList()), '%PDF');
  });
}
