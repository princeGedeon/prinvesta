import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/formatters.dart';
import '../models/finance_data.dart';
import 'finance_service.dart';

class ExportService {
  Uint8List excel(FinanceData data, DateTime month) {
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

  Uint8List csv(FinanceData data) {
    String cell(Object? value) {
      var text = value?.toString() ?? '';
      if (RegExp(r'^\s*[=+\-@]').hasMatch(text)) text = "'$text";
      return '"${text.replaceAll('"', '""')}"';
    }

    final rows = <List<Object?>>[
      [
        'Date',
        'Catégorie',
        'Montant FCFA',
        'Paiement',
        'Personne',
        'Commentaire',
      ],
      for (final t in data.transactions)
        [
          shortDate(t.date),
          data.category(t.categoryId).name,
          t.amount,
          t.payment,
          t.party,
          t.note,
        ],
    ];
    return Uint8List.fromList(
      utf8.encode(
        '\uFEFF${rows.map((r) => r.map(cell).join(';')).join('\r\n')}',
      ),
    );
  }

  Future<Uint8List> pdf(FinanceData data, DateTime month) async {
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
