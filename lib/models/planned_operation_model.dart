enum PlanRecurrence {
  once('Une seule fois'),
  monthly('Chaque mois');

  const PlanRecurrence(this.label);
  final String label;
}

enum PlanActionMode {
  manual('Manuel'),
  automatic('Automatique'),
  notification('Notification seulement');

  const PlanActionMode(this.label);
  final String label;
}

/// Projet ou charge prévue. Elle n'entre jamais dans le solde tant que
/// l'utilisateur ne l'a pas confirmée dans le journal.
class PlannedOperationModel {
  const PlannedOperationModel({
    required this.id,
    required this.categoryId,
    required this.accountId,
    required this.amount,
    required this.date,
    this.recurrence = PlanRecurrence.once,
    this.endDate,
    this.note = '',
    this.active = true,
    this.actionMode = PlanActionMode.manual,
    this.confirmedKeys = const {},
  });

  final String id, categoryId, accountId;

  /// Montant dans l'unité de référence historique (FCFA).
  final int amount;
  final DateTime date;
  final PlanRecurrence recurrence;
  final DateTime? endDate;
  final String note;
  final bool active;
  final PlanActionMode actionMode;

  /// Échéances déjà transformées en opérations réelles.
  final Set<String> confirmedKeys;

  String occurrenceKey(DateTime occurrence) =>
      recurrence == PlanRecurrence.monthly
      ? '${occurrence.year}-${occurrence.month.toString().padLeft(2, '0')}'
      : '${occurrence.year}-${occurrence.month.toString().padLeft(2, '0')}-${occurrence.day.toString().padLeft(2, '0')}';

  bool isConfirmed(DateTime occurrence) =>
      confirmedKeys.contains(occurrenceKey(occurrence));

  /// Renvoie l'échéance de ce projet pour [month], ou null si elle n'existe
  /// pas, est terminée ou a déjà été comptabilisée.
  DateTime? occurrenceIn(DateTime month) {
    if (!active) return null;
    final first = DateTime(date.year, date.month);
    final target = DateTime(month.year, month.month);
    if (target.isBefore(first)) return null;
    if (recurrence == PlanRecurrence.once &&
        (target.year != first.year || target.month != first.month)) {
      return null;
    }
    final lastDay = DateTime(month.year, month.month + 1, 0).day;
    final occurrence = DateTime(
      month.year,
      month.month,
      date.day <= lastDay ? date.day : lastDay,
    );
    if (endDate != null && occurrence.isAfter(endDate!)) return null;
    if (isConfirmed(occurrence)) return null;
    return occurrence;
  }

  PlannedOperationModel copyWith({
    String? id,
    String? categoryId,
    String? accountId,
    int? amount,
    DateTime? date,
    PlanRecurrence? recurrence,
    DateTime? endDate,
    bool clearEndDate = false,
    String? note,
    bool? active,
    PlanActionMode? actionMode,
    Set<String>? confirmedKeys,
  }) => PlannedOperationModel(
    id: id ?? this.id,
    categoryId: categoryId ?? this.categoryId,
    accountId: accountId ?? this.accountId,
    amount: amount ?? this.amount,
    date: date ?? this.date,
    recurrence: recurrence ?? this.recurrence,
    endDate: clearEndDate ? null : endDate ?? this.endDate,
    note: note ?? this.note,
    active: active ?? this.active,
    actionMode: actionMode ?? this.actionMode,
    confirmedKeys: confirmedKeys ?? this.confirmedKeys,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'categoryId': categoryId,
    'accountId': accountId,
    'amount': amount,
    'date': date.toIso8601String(),
    'recurrence': recurrence.name,
    'endDate': endDate?.toIso8601String(),
    'note': note,
    'active': active,
    'actionMode': actionMode.name,
    'confirmedKeys': confirmedKeys.toList(),
  };

  factory PlannedOperationModel.fromJson(Map<String, dynamic> j) =>
      PlannedOperationModel(
        id: j['id'],
        categoryId: j['categoryId'],
        accountId: j['accountId'],
        amount: j['amount'],
        date: DateTime.parse(j['date']),
        recurrence: PlanRecurrence.values.byName(
          j['recurrence'] ?? PlanRecurrence.once.name,
        ),
        endDate: j['endDate'] == null ? null : DateTime.parse(j['endDate']),
        note: j['note'] ?? '',
        active: j['active'] ?? true,
        actionMode: PlanActionMode.values.byName(
          j['actionMode'] ?? PlanActionMode.manual.name,
        ),
        confirmedKeys: {
          for (final key in (j['confirmedKeys'] as List? ?? const []))
            key as String,
        },
      );
}
