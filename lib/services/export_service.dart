import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/services.dart' show rootBundle;

import '../core/formatters.dart';
import '../models/finance_data.dart';
import '../models/export_options.dart';
import 'finance_service.dart';
import 'financial_report_service.dart';

class ExportService {
  Uint8List excel(FinanceData data, DateTime month, {ExportOptions? options}) =>
      _reportExcel(
        FinancialReport(
          data,
          options ?? ExportOptions(currency: data.settings.defaultCurrency),
        ),
      );

  /// Compatibility helper for old full-snapshot files. Not used by the UI.
  @Deprecated(
    'Use .prinvesta backup files. Reports do not contain raw snapshots.',
  )
  Uint8List legacyFullSnapshotExcel(FinanceData data, DateTime month) {
    final book = Excel.createExcel();
    void sheet(String name, List<String> headers, List<List<Object?>> rows) {
      final tab = book[name];
      tab.appendRow(headers.map(TextCellValue.new).toList());
      for (final row in rows) {
        tab.appendRow(
          row
              .map(
                (v) => v is int
                    ? IntCellValue(v)
                    : TextCellValue(v?.toString() ?? ''),
              )
              .toList(),
        );
      }
      for (var i = 0; i < headers.length; i++) {
        tab
            .cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
            .cellStyle = CellStyle(
          bold: true,
          fontColorHex: ExcelColor.white,
          backgroundColorHex: ExcelColor.fromHexString('#203855'),
        );
        tab.setColumnWidth(i, i == 0 ? 26 : 22);
      }
    }

    final finance = const FinanceService();
    final summary = finance.summarize(data, month);
    sheet(
      'Tableau de bord',
      ['Indicateur', 'Montant FCFA'],
      [
        ['Mois', monthLabel(month)],
        ['Revenus', summary.income],
        ['Consommation', summary.expenses],
        ['Famille', summary.family],
        ['Dons versés', summary.donations],
        ['Épargne nette', summary.savings],
        ['Disponible libre', summary.available],
        ['Patrimoine net', summary.netWorth],
        ...summary.reserves.entries.map((e) => [e.key, e.value]),
      ],
    );
    sheet(
      'Comptes',
      [
        'Compte',
        'Banque',
        'Devise',
        'Date du relevé',
        'Solde (devise)',
        'Équivalent FCFA',
      ],
      [
        for (final a in data.accounts)
          [
            a.name,
            a.bank,
            a.currency.code,
            shortDate(a.openingDate),
            finance.accountBalance(data, a, finance.endOfMonth(month)),
            finance.accountBalanceToBase(data, a, finance.endOfMonth(month)),
          ],
      ],
    );
    sheet(
      'Journal',
      [
        'Identifiant',
        'Date',
        'Catégorie',
        'Montant (devise)',
        'Devise',
        'Compte',
        'Paiement',
        'Personne ou tontine',
        'Aide famille',
        'Commentaire',
      ],
      [
        for (final t in [
          ...data.transactions,
        ]..sort((a, b) => a.date.compareTo(b.date)))
          [
            t.id,
            shortDate(t.date),
            data.category(t.categoryId).name,
            t.amount,
            data.account(t.accountId).currency.code,
            data.account(t.accountId).name,
            t.payment,
            t.party,
            t.familyHelp,
            t.note,
          ],
      ],
    );
    sheet(
      'Budgets',
      ['Mois', 'Catégorie', 'Budget FCFA'],
      [
        for (final b in data.budgets)
          [monthLabel(b.month), data.category(b.categoryId).name, b.amount],
      ],
    );
    sheet(
      'Engagements',
      [
        'Nom',
        'Type',
        'Montant',
        'Périodicité',
        'Début',
        'Échéance',
        'Objectif',
        'Solde antérieur',
      ],
      [
        for (final c in data.commitments)
          [
            c.name,
            c.type.label,
            c.amount,
            c.frequency.label,
            shortDate(c.startDate),
            c.dueDate == null ? '' : shortDate(c.dueDate!),
            c.targetAmount,
            c.openingBalance,
          ],
      ],
    );
    sheet(
      'Planification',
      [
        'Catégorie',
        'Compte',
        'Montant FCFA',
        'Début',
        'Répétition',
        'Fin',
        'Note',
        'Active',
      ],
      [
        for (final p in data.plannedOperations)
          [
            data.category(p.categoryId).name,
            data.account(p.accountId).name,
            p.amount,
            shortDate(p.date),
            p.recurrence.label,
            p.endDate == null ? '' : shortDate(p.endDate!),
            p.note,
            p.active ? 'Oui' : 'Non',
          ],
      ],
    );
    sheet(
      'Catégories',
      ['Nom', 'Type', 'Rubrique', 'Groupe', 'Éligible dîme'],
      [
        for (final c in data.categories)
          [
            c.name,
            c.type.label,
            c.section,
            c.group.label,
            c.titheEligible ? 'Oui' : 'Non',
          ],
      ],
    );
    sheet(
      'Bilans',
      ['Mois', 'Note sur 10', 'Points positifs', 'Regrets', 'Actions'],
      [
        for (final r in data.reviews)
          [monthLabel(r.month), r.rating, r.positive, r.regrets, r.actions],
      ],
    );
    final encoded = base64Encode(utf8.encode(jsonEncode(data.toJson())));
    final raw = book['Prinvesta données'];
    raw.appendRow([TextCellValue('prinvesta-json-v1')]);
    for (var i = 0; i < encoded.length; i += 30000) {
      raw.appendRow([
        IntCellValue(i ~/ 30000),
        TextCellValue(
          encoded.substring(i, math.min(i + 30000, encoded.length)),
        ),
      ]);
    }
    book.delete('Sheet1');
    return Uint8List.fromList(book.encode()!);
  }

  Uint8List csv(FinanceData data, {ExportOptions? options}) {
    String cell(Object? value) {
      var text = value?.toString() ?? '';
      if (RegExp(r'^\s*[=+\-@]').hasMatch(text)) text = "'$text";
      return '"${text.replaceAll('"', '""')}"';
    }

    final report = FinancialReport(
      data,
      options ?? ExportOptions(currency: data.settings.defaultCurrency),
    );
    final rows = <List<Object?>>[report.journalHeaders, ...report.journal];
    return Uint8List.fromList(
      utf8.encode(
        '\uFEFF${rows.map((r) => r.map(cell).join(';')).join('\r\n')}',
      ),
    );
  }

  Future<Uint8List> pdf(
    FinanceData data,
    DateTime month, {
    ExportOptions? options,
  }) async {
    return _reportPdf(
      FinancialReport(
        data,
        options ??
            ExportOptions(
              currency: data.settings.defaultCurrency,
              from: DateTime(month.year, month.month),
              to: DateTime(month.year, month.month + 1, 0),
            ),
      ),
    );
  }

  Uint8List _reportExcel(FinancialReport report) {
    final book = Excel.createExcel();
    void sheet(String name, List<String> headers, List<List<Object?>> rows) {
      final tab = book[name];
      tab.appendRow(headers.map(TextCellValue.new).toList());
      for (final row in rows) {
        tab.appendRow(
          row
              .map(
                (value) => value is int
                    ? IntCellValue(value)
                    : value is double
                    ? DoubleCellValue(value)
                    : TextCellValue(value?.toString() ?? ''),
              )
              .toList(),
        );
      }
      for (var column = 0; column < headers.length; column++) {
        tab
            .cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: 0))
            .cellStyle = CellStyle(
          bold: true,
          fontColorHex: ExcelColor.white,
          backgroundColorHex: ExcelColor.fromHexString('#203855'),
        );
        tab.setColumnWidth(column, 26);
      }
    }

    final data = report.data;
    final organization = data.settings.organization;
    sheet(
      'Rapport',
      ['Informations', 'Valeur'],
      [
        ['Profil', organization.kind.label],
        ['Nom', organization.name],
        ['Identifiant', organization.registration],
        ['Coordonnées', organization.address],
        ['Période', report.period],
        ['Devise export', report.options.currency.code],
        [
          'Conversion',
          'Taux enregistrés : 1 EUR = ${data.settings.eurRate} XOF ; 1 USD = ${data.settings.usdRate} XOF. Pas des cours historiques.',
        ],
        [
          'Nature',
          'Suivi de trésorerie. Pas de comptes annuels certifiés, ni calcul de paie ou déclaration fiscale.',
        ],
        [
          'Confidentialité',
          'Rapport filtré, sans instantané de restauration, sans fichiers joints ni logo binaire.',
        ],
        ...report.indicators,
      ],
    );
    sheet(
      'Par catégorie',
      ['Catégorie et type', 'Montant ${report.options.currency.code}'],
      [
        for (final entry in report.categories.entries)
          [entry.key, report.major(entry.value, report.options.currency)],
      ],
    );
    sheet(
      'Comptes à la clôture',
      [
        'Compte',
        'Banque',
        'Date de solde',
        'Montant original',
        'Devise',
        'Équivalent ${report.options.currency.code}',
      ],
      [
        for (final account in data.accounts)
          [
            account.name,
            account.bank,
            shortDate(report.closingDate),
            report.major(
              FinancialReport.finance.accountBalance(
                data,
                account,
                report.closingDate,
              ),
              account.currency,
            ),
            account.currency.code,
            report.baseValue(
              FinancialReport.finance.accountBalanceToBase(
                data,
                account,
                report.closingDate,
              ),
            ),
          ],
      ],
    );
    sheet(
      'Budgets',
      ['Mois', 'Catégorie', 'Budget ${report.options.currency.code}', 'Portée'],
      [
        for (final budget in data.budgets.where(
          (b) =>
              (report.options.from == null ||
                  !DateTime(b.month.year, b.month.month + 1, 0).isBefore(
                    DateTime(
                      report.options.from!.year,
                      report.options.from!.month,
                      report.options.from!.day,
                    ),
                  )) &&
              (report.options.to == null ||
                  !DateTime(
                    b.month.year,
                    b.month.month,
                  ).isAfter(report.options.to!)),
        ))
          [
            monthLabel(budget.month),
            data.category(budget.categoryId).name,
            report.baseValue(budget.amount),
            'Budget mensuel entier, non proratisé',
          ],
      ],
    );
    if (report.options.includeJournal) {
      sheet('Journal', report.journalHeaders, report.journal);
    }
    book.delete('Sheet1');
    return Uint8List.fromList(book.encode()!);
  }

  Future<Uint8List> _reportPdf(FinancialReport report) async {
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
    );
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );
    final organization = report.data.settings.organization;
    pw.MemoryImage? logo;
    if (report.options.includeLogo && organization.logoBase64.isNotEmpty) {
      try {
        logo = pw.MemoryImage(base64Decode(organization.logoBase64));
      } catch (_) {
        /* Invalid legacy logos are omitted. */
      }
    }
    String amount(num value) =>
        value.toStringAsFixed(report.options.currency.decimals);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        footer: (context) => pw.Text(
          'Prinvesta · Confidentiel · ${context.pageNumber}/${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 8),
        ),
        build: (_) => [
          pw.Row(
            children: [
              if (logo != null) ...[
                pw.Image(logo, width: 64, height: 64, fit: pw.BoxFit.contain),
                pw.SizedBox(width: 16),
              ],
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      organization.name.isEmpty
                          ? 'Prinvesta'
                          : organization.name,
                      style: pw.TextStyle(font: bold, fontSize: 22),
                    ),
                    pw.Text('${organization.kind.label} · Rapport financier'),
                    if (organization.registration.isNotEmpty)
                      pw.Text(organization.registration),
                    if (organization.address.isNotEmpty)
                      pw.Text(organization.address),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text('Période : ${report.period}'),
          pw.Text(
            'Devise : ${report.options.currency.code} · Soldes au ${shortDate(report.closingDate)}',
          ),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: ['Indicateur', report.options.currency.code],
            data: [
              for (final row in report.indicators)
                [row[0], amount(row[1] as num)],
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text('Ventilation par catégorie', style: pw.TextStyle(font: bold)),
          pw.TableHelper.fromTextArray(
            headers: ['Catégorie', report.options.currency.code],
            data: [
              for (final entry in report.categories.entries)
                [
                  entry.key,
                  amount(report.major(entry.value, report.options.currency)),
                ],
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Soldes de comptes à la clôture',
            style: pw.TextStyle(font: bold),
          ),
          pw.TableHelper.fromTextArray(
            headers: ['Compte', report.options.currency.code],
            data: [
              for (final account in report.data.accounts)
                [
                  account.name,
                  amount(
                    report.baseValue(
                      FinancialReport.finance.accountBalanceToBase(
                        report.data,
                        account,
                        report.closingDate,
                      ),
                    ),
                  ),
                ],
            ],
          ),
          if (report.options.includeJournal) ...[
            pw.SizedBox(height: 18),
            pw.Text('Journal de la période', style: pw.TextStyle(font: bold)),
            pw.TableHelper.fromTextArray(
              headers: [
                'Date',
                'Catégorie / tiers',
                report.options.currency.code,
              ],
              data: [
                for (final transaction in report.transactions)
                  [
                    shortDate(transaction.date),
                    '${report.data.category(transaction.categoryId).name}\n${transaction.party}',
                    amount(
                      report.major(
                        report.transactionValue(transaction),
                        report.options.currency,
                      ),
                    ),
                  ],
              ],
              cellStyle: const pw.TextStyle(fontSize: 8),
            ),
          ],
          pw.SizedBox(height: 18),
          pw.Text(
            'Conversions aux taux enregistrés : 1 EUR = ${report.data.settings.eurRate} XOF ; 1 USD = ${report.data.settings.usdRate} XOF. Les montants de la période sont des mouvements ; les soldes conservent l’historique antérieur.',
            style: const pw.TextStyle(fontSize: 9),
          ),
          pw.Text(
            'État de suivi de trésorerie, non certifié. Ne remplace ni les comptes annuels, ni la paie légale, ni les déclarations fiscales. Les fichiers justificatifs ne sont pas inclus dans ce rapport.',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ],
      ),
    );
    return doc.save();
  }

  Future<Uint8List> legacyPdf(FinanceData data, DateTime month) async {
    final s = const FinanceService().summarize(data, month),
        doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (_) => [
          pw.Text(
            'Prinvesta',
            style: pw.TextStyle(
              fontSize: 26,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Bilan financier - ${monthLabel(month)}'),
          pw.SizedBox(height: 24),
          pw.TableHelper.fromTextArray(
            headers: ['Indicateur', 'FCFA'],
            data: [
              ['Revenus', money(s.income)],
              ['Dépenses de consommation', money(s.expenses)],
              ['Soutien familial', money(s.family)],
              ['Dons versés', money(s.donations)],
              ['Épargne nette', money(s.savings)],
              ['Disponible libre', money(s.available)],
              ['Créances', money(s.receivables)],
              ['Dettes', money(s.debts)],
              ['Patrimoine net', money(s.netWorth)],
            ],
          ),
          pw.SizedBox(height: 24),
          pw.Text(
            'Engagements encore à financer',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          ...s.reserves.entries.map(
            (e) => pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 4),
              child: pw.Text('${e.key} : ${money(e.value)}'),
            ),
          ),
          pw.SizedBox(height: 24),
          pw.Text(
            'Document confidentiel. Les chiffres dépendent des opérations et soldes enregistrés.',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ],
      ),
    );
    return doc.save();
  }
}
