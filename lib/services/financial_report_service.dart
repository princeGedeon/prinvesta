import '../core/formatters.dart';
import '../models/export_options.dart';
import '../models/finance_data.dart';
import 'finance_service.dart';

/// Report movements use exact date bounds. Balances retain the full history.
class FinancialReport {
  FinancialReport(this.data, this.options, {DateTime? now}) {
    options.validate();
    transactions =
        data.transactions.where((t) => options.contains(t.date)).toList()
          ..sort((a, b) => a.date.compareTo(b.date));
    final end = options.to ?? now ?? DateTime.now();
    closingDate = DateTime(end.year, end.month, end.day, 23, 59, 59, 999, 999);
  }
  final FinanceData data;
  final ExportOptions options;
  late final List<TransactionModel> transactions;
  late final DateTime closingDate;
  static const finance = FinanceService();

  String get period =>
      '${options.from == null ? 'Début du suivi' : shortDate(options.from!)} — ${options.to == null ? 'Toutes dates du journal' : shortDate(options.to!)}';
  int convertBase(int amount) =>
      finance.convert(data, amount, Currency.xof, options.currency);
  num major(int minor, Currency currency) =>
      currency.factor == 1 ? minor : minor / currency.factor;
  num baseValue(int amount) => major(convertBase(amount), options.currency);
  int transactionValue(TransactionModel t) => finance.convert(
    data,
    t.amount,
    data.account(t.accountId).currency,
    options.currency,
  );
  int total(OperationType type) => transactions
      .where((t) => data.category(t.categoryId).type == type)
      .fold(0, (sum, t) => sum + transactionValue(t));
  int get income => total(OperationType.income);
  int get expenses =>
      total(OperationType.expense) +
      total(OperationType.family) +
      total(OperationType.donation);
  List<List<Object?>> get indicators => [
    ['Recettes / revenus de la période', major(income, options.currency)],
    [
      'Dépenses de la période (hors transferts et financement)',
      major(expenses, options.currency),
    ],
    [
      'Recettes moins dépenses (pas un résultat comptable)',
      major(income - expenses, options.currency),
    ],
    [
      'Épargne / réserves nettes de la période',
      major(total(OperationType.savings), options.currency),
    ],
    ['Emprunts reçus', major(total(OperationType.borrowing), options.currency)],
    [
      'Dettes remboursées',
      major(total(OperationType.debtRepayment), options.currency),
    ],
    ['Prêts accordés', major(total(OperationType.loan), options.currency)],
    [
      'Remboursements de prêts reçus',
      major(total(OperationType.loanRepayment), options.currency),
    ],
  ];

  Map<String, int> get categories {
    final result = <String, int>{};
    for (final transaction in transactions) {
      final category = data.category(transaction.categoryId);
      final label = '${category.type.label} · ${category.name}';
      result.update(
        label,
        (value) => value + transactionValue(transaction),
        ifAbsent: () => transactionValue(transaction),
      );
    }
    return result;
  }

  List<List<Object?>> get journal => [
    for (final t in transactions)
      [
        t.id,
        shortDate(t.date),
        data.category(t.categoryId).name,
        data.category(t.categoryId).type.label,
        major(t.amount, data.account(t.accountId).currency),
        data.account(t.accountId).currency.code,
        major(transactionValue(t), options.currency),
        options.currency.code,
        data.account(t.accountId).name,
        t.party,
        t.payment,
        t.note,
        data.documents
            .where(
              (d) => d.owner == DocumentOwner.transaction && d.ownerId == t.id,
            )
            .map((d) => '${d.title} [${d.fileName}] ${d.reference}')
            .join(' | '),
      ],
  ];

  List<String> get journalHeaders => [
    'Identifiant',
    'Date',
    'Catégorie',
    'Type',
    'Montant original',
    'Devise originale',
    'Montant ${options.currency.code}',
    'Devise export',
    'Compte',
    'Tiers / bénéficiaire',
    'Paiement',
    'Commentaire',
    'Références des pièces (fichiers non inclus)',
  ];
}
