class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.date,
    required this.categoryId,
    required this.accountId,
    required this.amount,
    this.destinationAccountId,
    this.commitmentId,
    this.plannedOperationId,
    this.plannedOccurrenceKey,
    this.party = '',
    this.payment = 'Espèces',
    this.familyHelp = '',
    this.note = '',
    this.essentialOverride,
    this.fixedOverride,
    this.titheEligibleOverride,
  });
  final String id, categoryId, accountId;
  final DateTime date;

  /// Positif, sauf un retrait d'épargne représenté par un montant négatif.
  final int amount;
  final String? destinationAccountId,
      commitmentId,
      plannedOperationId,
      plannedOccurrenceKey;
  final String party, payment, familyHelp, note;
  final bool? essentialOverride, fixedOverride, titheEligibleOverride;
  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date.toIso8601String(),
    'categoryId': categoryId,
    'accountId': accountId,
    'amount': amount,
    'destinationAccountId': destinationAccountId,
    'commitmentId': commitmentId,
    'plannedOperationId': plannedOperationId,
    'plannedOccurrenceKey': plannedOccurrenceKey,
    'party': party,
    'payment': payment,
    'familyHelp': familyHelp,
    'note': note,
    'essentialOverride': essentialOverride,
    'fixedOverride': fixedOverride,
    'titheEligibleOverride': titheEligibleOverride,
  };
  factory TransactionModel.fromJson(Map<String, dynamic> j) => TransactionModel(
    id: j['id'],
    date: DateTime.parse(j['date']),
    categoryId: j['categoryId'],
    accountId: j['accountId'],
    amount: j['amount'],
    destinationAccountId: j['destinationAccountId'],
    commitmentId: j['commitmentId'],
    plannedOperationId: j['plannedOperationId'],
    plannedOccurrenceKey: j['plannedOccurrenceKey'],
    party: j['party'] ?? '',
    payment: j['payment'] ?? '',
    familyHelp: j['familyHelp'] ?? '',
    note: j['note'] ?? '',
    essentialOverride: j['essentialOverride'],
    fixedOverride: j['fixedOverride'],
    titheEligibleOverride: j['titheEligibleOverride'],
  );
}
