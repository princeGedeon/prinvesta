import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../core/formatters.dart';
import '../models/finance_data.dart';
import 'finance_service.dart';
import 'reference_data_service.dart';
import 'xlsx_reader.dart';

class ImportPreview {
  const ImportPreview({
    required this.data,
    this.warnings = const [],
    this.errors = const [],
  });
  final FinanceData data;
  final List<String> warnings, errors;
}

class ExcelImportService {
  ImportPreview preview(Uint8List bytes) {
    final reader = XlsxReader(bytes);
    if (reader.sheetNames.contains('Prinvesta données')) {
      final cells = reader.sheet('Prinvesta données');
      if (cells['A1'] != 'prinvesta-json-v1') {
        throw const FormatException('Format Prinvesta inconnu.');
      }
      final chunks = <String>[];
      for (var row = 2; cells.containsKey('B$row'); row++) {
        chunks.add(cells['B$row']!);
      }
      final data = FinanceData.fromJson(
        jsonDecode(utf8.decode(base64Decode(chunks.join())))
            as Map<String, dynamic>,
      );
      const FinanceService().validate(data);
      return ImportPreview(
        data: data,
        warnings: const [
          'Import complet : les données du profil seront remplacées, pas fusionnées.',
        ],
      );
    }
    return _legacy(reader);
  }

  ImportPreview _legacy(XlsxReader reader) {
    int number(String? s) {
      if (s == null || s.isEmpty) return 0;
      final n = double.tryParse(s);
      if (n == null || !n.isFinite || n != n.roundToDouble()) {
        throw FormatException('Montant non entier : $s');
      }
      return n.toInt();
    }

    String key(String s) => s.trim().toLowerCase();
    final warnings = <String>[
      'Le classeur ne conserve pas l’historique des budgets : les budgets présents seront copiés dans les mois importés.',
      'Les soldes Excel sont des relevés manuels, pas des soldes de départ. Ils seront repris à la date du relevé ; les soldes antérieurs ne sont pas reconstituables.',
      'Le taux des dons présent dans Excel sera appliqué à toute la période importée. Aucun ancien changement de taux ne peut être déduit.',
      'Les formules et macros ne sont pas importées. Les calculs sont refaits par Prinvesta.',
    ];
    final errors = <String>[];
    final params = reader.sheet('Paramètres');
    final start = monthOf(reader.date(params['C4']) ?? DateTime.now());
    final rate = ((double.tryParse(params['C5'] ?? '') ?? .1) * 10000).round();
    final settings = SettingsModel(
      startDate: start,
      titheRules: [TitheRule(from: start, basisPoints: rate)],
      alertPercent: ((double.tryParse(params['C6'] ?? '') ?? .8) * 100).round(),
    );
    final categories = <CategoryModel>[];
    final categoryByName = <String, CategoryModel>{};
    final sourceBudgets = <String, int>{};
    for (final row in reader.table('tCategories', 'Paramètres')) {
      final name = row['Catégorie']!.trim();
      if (name.isEmpty) continue;
      final type = OperationType.values
          .where((e) => e.label == row['Type'])
          .firstOrNull;
      if (type == null) {
        errors.add('Catégorie « $name » : type inconnu.');
        continue;
      }
      if (categoryByName.containsKey(key(name))) {
        errors.add('Catégorie dupliquée : $name.');
        continue;
      }
      final category = CategoryModel(
        id: ReferenceDataService.categoryId(name),
        name: name,
        type: type,
        section: row['Rubrique'] ?? '',
        group:
            BudgetGroup.values
                .where((e) => e.label == row['Groupe'])
                .firstOrNull ??
            BudgetGroup.neutral,
        essential: row['Priorité par défaut'] != 'Facultatif',
        fixed: row['Nature par défaut'] == 'Fixe',
        titheEligible: row['Éligible dîme'] == 'Oui',
      );
      categories.add(category);
      categoryByName[key(name)] = category;
      sourceBudgets[category.id] = number(row['Budget mensuel']);
    }
    final dashboard = reader.sheet('Tableau de bord');
    final snapshot = reader.date(dashboard['G34']);
    if (snapshot == null) {
      warnings.add(
        'Date des soldes absente : les soldes seront datés d’aujourd’hui. Vérifiez-les après import.',
      );
    }
    final balanceDate = snapshot ?? DateTime.now();
    final mobileBalance = number(dashboard['G15']);
    final accounts = [
      AccountModel(
        id: const Uuid().v4(),
        name: 'Compte bancaire',
        bank: 'Banque principale',
        openingDate: balanceDate,
        openingBalance: number(dashboard['G14']),
      ),
      // Un compte Mobile Money n'est recréé que s'il existait déjà dans le
      // classeur importé. Il n'est jamais créé par défaut.
      if (mobileBalance != 0)
        AccountModel(
          id: const Uuid().v4(),
          name: 'Mobile Money',
          bank: 'Mobile Money',
          openingDate: balanceDate,
          openingBalance: mobileBalance,
        ),
      AccountModel(
        id: const Uuid().v4(),
        name: 'Espèces',
        bank: 'Espèces',
        openingDate: balanceDate,
        openingBalance: number(dashboard['G16']),
      ),
      AccountModel(
        id: const Uuid().v4(),
        name: 'Épargne',
        bank: 'Épargne interne',
        openingDate: balanceDate,
        openingBalance: number(dashboard['G29']),
        isSavings: true,
      ),
    ];
    final bankAccount = accounts.firstWhere((a) => a.name == 'Compte bancaire');
    final cashAccount = accounts.firstWhere((a) => a.name == 'Espèces');
    final savingsAccount = accounts.firstWhere((a) => a.isSavings);
    final mobileAccount = accounts
        .where((a) => a.name == 'Mobile Money')
        .firstOrNull;
    final commitments = <CommitmentModel>[];
    String categoryFor(OperationType type) =>
        categories.firstWhere((e) => e.type == type).id;
    Frequency frequency(String? label) =>
        Frequency.values.where((e) => e.label == label).firstOrNull ??
        Frequency.monthly;
    for (final row in reader.table('tCharges', 'Charges fixes')) {
      final category = categoryByName[key(row['Charge'] ?? '')];
      if (category == null || number(row['Montant prévu']) == 0) continue;
      final first = reader.date(row['Premier mois dû']) ?? start;
      final day = number(row['Jour de paiement']);
      final due = DateTime(
        first.year,
        first.month,
        day.clamp(1, DateTime(first.year, first.month + 1, 0).day),
      );
      commitments.add(
        CommitmentModel(
          id: const Uuid().v4(),
          name: category.name,
          type: CommitmentType.fixedCharge,
          categoryId: category.id,
          startDate: due,
          amount: number(row['Montant prévu']),
          frequency: frequency(row['Périodicité']),
          note: row['Détail'] ?? '',
        ),
      );
    }
    for (final row in reader.table('tEpargne', 'Épargne')) {
      final category = categoryByName[key(row['Objectif'] ?? '')];
      if (category == null ||
          (number(row['Montant cible']) == 0 &&
              (row['Mon projet'] ?? '').isEmpty)) {
        continue;
      }
      commitments.add(
        CommitmentModel(
          id: const Uuid().v4(),
          name: (row['Mon projet'] ?? '').isEmpty
              ? category.name
              : row['Mon projet']!,
          type: CommitmentType.savingsGoal,
          categoryId: category.id,
          startDate: start,
          amount: sourceBudgets[category.id] ?? 0,
          targetAmount: number(row['Montant cible']),
          dueDate: reader.date(row['Date objectif']),
        ),
      );
    }
    for (final row in reader.table('tTontines', 'Tontines')) {
      final name = row['Tontine']?.trim() ?? '';
      if (name.isEmpty) continue;
      commitments.add(
        CommitmentModel(
          id: const Uuid().v4(),
          name: name,
          type: CommitmentType.tontine,
          categoryId: categoryFor(OperationType.tontineContribution),
          startDate: reader.date(row['Date de début']) ?? start,
          amount: number(row['Cotisation']),
          frequency: frequency(row['Périodicité']),
          members: number(row['Nombre de membres']).clamp(1, 100000),
          rank: number(row['Mon rang']).clamp(1, 100000),
          dueDate: reader.date(row['Date de réception prévue']),
          active: row['Statut'] != 'Terminée',
        ),
      );
    }
    for (final row in reader.table('tPrets', 'Prêts accordés')) {
      final name = row['Personne']?.trim() ?? '';
      if (name.isEmpty) continue;
      commitments.add(
        CommitmentModel(
          id: const Uuid().v4(),
          name: name,
          type: CommitmentType.loan,
          categoryId: categoryFor(OperationType.loan),
          startDate: reader.date(row['Date du prêt']) ?? start,
          dueDate: reader.date(row['Date de remboursement promise']),
          openingBalance: number(row['Déjà prêté avant le suivi']),
          note: row['Objet'] ?? '',
        ),
      );
    }
    for (final row in reader.table('tDettes', 'Dettes')) {
      final name = row['Créancier']?.trim() ?? '';
      if (name.isEmpty) continue;
      commitments.add(
        CommitmentModel(
          id: const Uuid().v4(),
          name: name,
          type: CommitmentType.debt,
          categoryId: categoryFor(OperationType.debtRepayment),
          startDate: reader.date(row['Date emprunt']) ?? start,
          dueDate: reader.date(row['Date de fin prévue']),
          amount: number(row['Mensualité prévue']),
          openingBalance: number(row['Dette avant le suivi']),
          note: row['Objet'] ?? '',
        ),
      );
    }
    final transactions = <TransactionModel>[];
    var rowIndex = 5;
    for (final row in reader.table('tJournal', 'Journal')) {
      rowIndex++;
      if ([
        'Date',
        'Catégorie',
        'Montant',
      ].every((k) => (row[k] ?? '').isEmpty)) {
        continue;
      }
      try {
        final category = categoryByName[key(row['Catégorie'] ?? '')];
        final date = reader.date(row['Date']);
        if (category == null || date == null) {
          throw const FormatException('Date ou catégorie invalide.');
        }
        final payment = row['Paiement'] ?? '';
        final isCash = payment.contains('Espèces') || payment.contains('Cash');
        final isMobile =
            payment.contains('MoMo') ||
            payment.contains('Money') ||
            payment.contains('Orange') ||
            payment.contains('Wave');
        final account = isCash
            ? cashAccount
            : isMobile
            ? mobileAccount ?? bankAccount
            : bankAccount;
        final party = row['Personne ou tontine'] ?? '';
        CommitmentModel? contract;
        if (category.type.needsCommitment) {
          final contractType = switch (category.type) {
            OperationType.loan ||
            OperationType.loanRepayment => CommitmentType.loan,
            OperationType.borrowing ||
            OperationType.debtRepayment => CommitmentType.debt,
            _ => CommitmentType.tontine,
          };
          final matching = commitments
              .where((c) => c.type == contractType && key(c.name) == key(party))
              .toList();
          if (matching.length != 1) {
            throw FormatException('Fiche absente ou ambiguë pour « $party ».');
          }
          contract = matching.single;
        } else {
          final matching = commitments
              .where((c) => c.categoryId == category.id)
              .toList();
          if (matching.length == 1) contract = matching.single;
        }
        transactions.add(
          TransactionModel(
            id: const Uuid().v4(),
            date: date,
            categoryId: category.id,
            accountId: account.id,
            amount: number(row['Montant']),
            destinationAccountId: category.type == OperationType.savings
                ? savingsAccount.id
                : null,
            commitmentId: contract?.id,
            party: party,
            payment: payment,
            familyHelp: row['Aide famille'] ?? '',
            note: row['Commentaire'] ?? '',
            essentialOverride: (row['Essentiel ou facultatif'] ?? '').isEmpty
                ? null
                : row['Essentiel ou facultatif'] == 'Essentiel',
            fixedOverride: (row['Fixe ou variable'] ?? '').isEmpty
                ? null
                : row['Fixe ou variable'] == 'Fixe',
          ),
        );
      } catch (e) {
        errors.add('Journal, ligne $rowIndex : $e');
      }
    }
    final months = {
      monthOf(DateTime.now()),
      start,
      ...transactions.map((t) => monthOf(t.date)),
    };
    final budgets = [
      for (final month in months)
        for (final entry in sourceBudgets.entries)
          if (entry.value > 0)
            BudgetModel(
              categoryId: entry.key,
              month: month,
              amount: entry.value,
            ),
    ];
    final reviews = <ReviewModel>[];
    for (final row in reader.table('tBilan', 'Bilan du mois')) {
      if ([
        'Note sur 10',
        "Ce qui s'est bien passé",
        'Dépenses que je regrette',
        'Mesures pour le mois prochain',
      ].every((k) => (row[k] ?? '').isEmpty)) {
        continue;
      }
      DateTime? month;
      try {
        month = DateFormat('MMMM yyyy', 'fr_FR').parseLoose(row['Mois']!);
      } catch (_) {
        month = reader.date(row['Mois']);
      }
      if (month == null) {
        warnings.add('Une note de bilan sans mois reconnu a été ignorée.');
        continue;
      }
      reviews.add(
        ReviewModel(
          month: monthOf(month),
          rating: number(row['Note sur 10']),
          positive: row["Ce qui s'est bien passé"] ?? '',
          regrets: row['Dépenses que je regrette'] ?? '',
          actions: row['Mesures pour le mois prochain'] ?? '',
        ),
      );
    }
    final data = FinanceData(
      settings: settings,
      accounts: accounts,
      categories: categories,
      transactions: transactions,
      budgets: budgets,
      commitments: commitments,
      reviews: reviews,
    );
    try {
      const FinanceService().validate(data);
    } catch (e) {
      errors.add(e.toString());
    }
    return ImportPreview(data: data, warnings: warnings, errors: errors);
  }
}
