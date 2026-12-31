import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:prinvesta/models/export_options.dart';
import 'package:prinvesta/models/finance_data.dart';
import 'package:prinvesta/services/export_service.dart';
import 'package:prinvesta/services/finance_service.dart';
import 'package:prinvesta/services/financial_report_service.dart';

import '../helpers/fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('fr_FR'));

  FinanceData sample() {
    var data = fixture();
    data = data.copyWith(
      settings: SettingsModel.fromJson({
        ...data.settings.toJson(),
        'eurRate': 655.957,
        'usdRate': 600.0,
      }),
      transactions: [
        operation(
          data,
          'jan-income',
          OperationType.income,
          100000,
          date: DateTime(2026, 1, 15),
        ),
        operation(
          data,
          'jan-expense',
          OperationType.expense,
          50000,
          date: DateTime(2026, 1, 20),
        ),
        operation(
          data,
          'feb-income',
          OperationType.income,
          200000,
          date: DateTime(2026, 2, 5),
        ),
      ],
    );
    return data;
  }

  test('le rapport filtre la période et convertit dans la devise choisie', () {
    final data = sample();
    final options = ExportOptions(
      currency: Currency.eur,
      from: DateTime(2026, 1, 1),
      to: DateTime(2026, 1, 31),
    );
    final report = FinancialReport(data, options, now: DateTime(2026, 3, 1));
    final finance = const FinanceService();

    expect(report.transactions.map((t) => t.id), ['jan-income', 'jan-expense']);
    expect(
      report.income,
      finance.convert(data, 100000, Currency.xof, Currency.eur),
    );
    expect(
      report.expenses,
      finance.convert(data, 50000, Currency.xof, Currency.eur),
    );
    expect(
      report.indicators.first[1],
      report.major(report.income, options.currency),
    );
    expect(report.closingDate, DateTime(2026, 1, 31, 23, 59, 59, 999, 999));
    expect(report.period, contains('31/01/2026'));
  });

  test('une période inversée est refusée', () {
    final options = ExportOptions(
      currency: Currency.xof,
      from: DateTime(2026, 2, 1),
      to: DateTime(2026, 1, 1),
    );
    expect(
      () => FinancialReport(sample(), options),
      throwsA(isA<FormatException>()),
    );
  });

  test(
    'CSV et Excel exportent la période, la devise et les montants lisibles',
    () {
      final data = sample();
      final options = ExportOptions(
        currency: Currency.eur,
        from: DateTime(2026, 1, 1),
        to: DateTime(2026, 1, 31),
      );
      final csv = utf8.decode(ExportService().csv(data, options: options));
      expect(csv, contains('Montant EUR'));
      expect(csv, contains('100000'));
      expect(csv, contains('XOF'));
      expect(csv, isNot(contains('200000')));
      expect(csv, contains('152.45'));

      final bytes = ExportService().excel(
        data,
        DateTime(2026, 1),
        options: options,
      );
      final book = Excel.decodeBytes(bytes);
      expect(
        book.tables.keys,
        containsAll(['Rapport', 'Journal', 'Par catégorie', 'Budgets']),
      );
      expect(book.tables.keys, isNot(contains('Prinvesta données')));
      expect(book.tables['Journal']!.rows.length, 3);
      final reportRows = book.tables['Rapport']!.rows
          .map(
            (row) => row.map((cell) => cell?.value.toString() ?? '').join(' '),
          )
          .join('\n');
      expect(reportRows, contains('EUR'));
      expect(reportRows, anyOf(contains('Entreprise'), contains('Personnel')));
    },
  );

  test(
    'PDF avec logo et devise personnalisée reste un document valide',
    () async {
      final data = sample();
      final withLogo = data.copyWith(
        settings: SettingsModel.fromJson({
          ...data.settings.toJson(),
          'organization': OrganizationModel(
            kind: ProfileKind.business,
            name: 'ACME SARL',
            registration: 'RCCM 123',
            logoBase64: 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
          ).toJson(),
        }),
      );
      final bytes = await ExportService().pdf(
        withLogo,
        DateTime(2026, 1),
        options: ExportOptions(
          currency: Currency.usd,
          from: DateTime(2026, 1, 1),
          to: DateTime(2026, 1, 31),
          includeLogo: true,
        ),
      );
      expect(ascii.decode(bytes.take(4).toList(), allowInvalid: true), '%PDF');
      expect(bytes.length, greaterThan(1000));
    },
  );

  test(
    'tous les formats disponibles sont des rapports sans instantané caché',
    () async {
      final data = sample();
      final options = ExportOptions(
        currency: Currency.xof,
        from: DateTime(2026, 1, 1),
        to: DateTime(2026, 1, 31),
      );
      final csv = utf8.decode(ExportService().csv(data, options: options));
      expect(csv, isNot(contains('prinvesta-json-v1')));
      final xlsx = Excel.decodeBytes(
        ExportService().excel(data, DateTime(2026, 1), options: options),
      );
      expect(xlsx.tables.keys, isNot(contains('Prinvesta données')));
      final pdf = await ExportService().pdf(
        data,
        DateTime(2026, 1),
        options: options,
      );
      expect(
        latin1.decode(pdf, allowInvalid: true),
        isNot(contains('prinvesta-json-v1')),
      );
    },
  );
}
