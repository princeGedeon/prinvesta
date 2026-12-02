import 'enums.dart';

/// Contrat financier. Les mouvements restent exclusivement dans le journal.
class CommitmentModel {
  const CommitmentModel({
    required this.id,
    required this.name,
    required this.type,
    required this.categoryId,
    required this.startDate,
    this.amount = 0,
    this.frequency = Frequency.monthly,
    this.dueDate,
    this.targetAmount = 0,
    this.openingBalance = 0,
    this.members = 1,
    this.rank = 1,
    this.active = true,
    this.note = '',
  });
  final String id, name, categoryId, note;
  final CommitmentType type;
  final Frequency frequency;
  final DateTime startDate;
  final DateTime? dueDate;
  final int amount, targetAmount, openingBalance, members, rank;
  final bool active;
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'categoryId': categoryId,
    'startDate': startDate.toIso8601String(),
    'amount': amount,
    'frequency': frequency.name,
    'dueDate': dueDate?.toIso8601String(),
    'targetAmount': targetAmount,
    'openingBalance': openingBalance,
    'members': members,
    'rank': rank,
    'active': active,
    'note': note,
  };
  factory CommitmentModel.fromJson(Map<String, dynamic> j) => CommitmentModel(
    id: j['id'],
    name: j['name'],
    type: CommitmentType.values.byName(j['type']),
    categoryId: j['categoryId'],
    startDate: DateTime.parse(j['startDate']),
    amount: j['amount'],
    frequency: Frequency.values.byName(j['frequency']),
    dueDate: j['dueDate'] == null ? null : DateTime.parse(j['dueDate']),
    targetAmount: j['targetAmount'],
    openingBalance: j['openingBalance'],
    members: j['members'],
    rank: j['rank'],
    active: j['active'],
    note: j['note'] ?? '',
  );
}
