import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/formatters.dart';
import '../models/finance_data.dart';
import '../services/background_sync_service.dart';
import '../services/finance_service.dart';
import 'session_controller.dart';

final financeServiceProvider = Provider((ref) => const FinanceService());
final financeControllerProvider =
    AsyncNotifierProvider<FinanceController, FinanceData?>(
      FinanceController.new,
    );
final selectedMonthProvider = NotifierProvider<MonthController, DateTime>(
  MonthController.new,
);
final notificationWarningProvider =
    NotifierProvider<WarningController, String?>(WarningController.new);

class WarningController extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? warning) => state = warning;
}

class MonthController extends Notifier<DateTime> {
  @override
  DateTime build() => monthOf(DateTime.now());
  void move(int delta) => state = DateTime(state.year, state.month + delta);
  void select(DateTime month) => state = monthOf(month);
}

class FinanceController extends AsyncNotifier<FinanceData?> {
  Future<void> _pending = Future.value();
  @override
  Future<FinanceData?> build() async {
    final repository = ref.watch(sessionControllerProvider).value?.repository;
    return repository?.load();
  }

  Future<void> mutate(FinanceData Function(FinanceData) update) {
    final repository = ref.read(sessionControllerProvider).value?.repository;
    final operation = _pending.then((_) async {
      if (repository == null ||
          repository != ref.read(sessionControllerProvider).value?.repository) {
        throw StateError('Déverrouillez votre profil.');
      }
      final previous = state.requireValue;
      if (previous == null) throw StateError('Aucune donnée chargée.');
      final next = update(previous);
      ref.read(financeServiceProvider).validate(next);
      await repository.save(next);
      if (ref.mounted &&
          repository == ref.read(sessionControllerProvider).value?.repository) {
        state = AsyncData(next);
      }
    });
    _pending = operation.catchError((Object _) {});
    return operation;
  }

  Future<void> saveTransaction(
    TransactionModel transaction, {
    List<DocumentModel> documents = const [],
  }) => mutate((d) {
    final category = d.category(transaction.categoryId);
    final frozen = TransactionModel.fromJson({
      ...transaction.toJson(),
      'titheEligibleOverride':
          transaction.titheEligibleOverride ?? category.titheEligible,
      'essentialOverride': transaction.essentialOverride ?? category.essential,
      'fixedOverride': transaction.fixedOverride ?? category.fixed,
    });
    return d.copyWith(
      documents: [
        ...d.documents,
        ...documents.map(
          (document) =>
              document.link(DocumentOwner.transaction, transaction.id),
        ),
      ],
      transactions: [
        ...d.transactions.where((t) => t.id != transaction.id),
        frozen,
      ],
    );
  });
  Future<void> deleteTransaction(String id) => mutate(
    (d) => d.copyWith(
      documents: [
        for (final doc in d.documents)
          doc.owner == DocumentOwner.transaction && doc.ownerId == id
              ? doc.link(null, null)
              : doc,
      ],
      transactions: d.transactions.where((t) => t.id != id).toList(),
    ),
  );
  Future<void> saveBudget(BudgetModel budget) => mutate(
    (d) => d.copyWith(
      budgets: [...d.budgets.where((b) => b.id != budget.id), budget],
    ),
  );
  Future<void> copyPreviousBudget(DateTime month) => mutate((d) {
    final previous = DateTime(month.year, month.month - 1);
    final existing = d.budgets
        .where((b) => sameMonth(b.month, month))
        .map((b) => b.categoryId)
        .toSet();
    return d.copyWith(
      budgets: [
        ...d.budgets,
        ...d.budgets
            .where(
              (b) =>
                  sameMonth(b.month, previous) &&
                  !existing.contains(b.categoryId),
            )
            .map(
              (b) => BudgetModel(
                categoryId: b.categoryId,
                month: month,
                amount: b.amount,
              ),
            ),
      ],
    );
  });
  Future<void> savePlannedOperation(PlannedOperationModel value) => mutate(
    (d) => d.copyWith(
      plannedOperations: [
        ...d.plannedOperations.where((e) => e.id != value.id),
        value,
      ],
    ),
  );
  Future<void> deletePlannedOperation(String id) => mutate(
    (d) => d.copyWith(
      documents: [
        for (final doc in d.documents)
          doc.owner == DocumentOwner.plan && doc.ownerId == id
              ? doc.link(null, null)
              : doc,
      ],
      plannedOperations: d.plannedOperations.where((e) => e.id != id).toList(),
    ),
  );
  Future<void> setPlannedOperationActive(String id, bool active) =>
      mutate((data) {
        if (!data.plannedOperations.any((plan) => plan.id == id)) {
          throw const FormatException('Cette planification n’existe plus.');
        }
        return data.copyWith(
          plannedOperations: [
            for (final plan in data.plannedOperations)
              plan.id == id ? plan.copyWith(active: active) : plan,
          ],
        );
      });
  Future<void> confirmPlannedOccurrence(
    PlannedOperationModel plan,
    DateTime occurrence,
  ) => mutate(
    (d) => const FinanceService().postPlannedOccurrence(d, plan, occurrence),
  );

  /// Comptabilise les échéances automatiques arrivées à terme.
  /// Retourne le nombre d'opérations réellement créées.
  Future<int> syncPlannedOperations({DateTime? now}) async {
    final current = state.requireValue;
    if (current == null) return 0;
    final result = const FinanceService().autoPostDuePlans(
      current,
      now ?? DateTime.now(),
    );
    if (!result.changed) return 0;
    await mutate((_) => result.data);
    return result.posted;
  }

  Future<void> saveCommitment(CommitmentModel value) => mutate(
    (d) => d.copyWith(
      commitments: [...d.commitments.where((e) => e.id != value.id), value],
    ),
  );
  Future<void> deleteCommitment(String id) => mutate((d) {
    if (d.transactions.any((t) => t.commitmentId == id)) {
      throw const FormatException(
        'Cette fiche est utilisée. Désactivez-la au lieu de la supprimer.',
      );
    }
    return d.copyWith(
      documents: [
        for (final doc in d.documents)
          doc.owner == DocumentOwner.commitment && doc.ownerId == id
              ? doc.link(null, null)
              : doc,
      ],
      commitments: d.commitments.where((e) => e.id != id).toList(),
    );
  });
  Future<void> saveAccount(AccountModel value) => mutate(
    (d) => d.copyWith(
      accounts: [...d.accounts.where((e) => e.id != value.id), value],
    ),
  );
  Future<void> saveCategory(CategoryModel value) => mutate((d) {
    final previous = d.categories.where((c) => c.id == value.id).firstOrNull;
    if (previous != null &&
        previous.type != value.type &&
        (d.transactions.any((t) => t.categoryId == value.id) ||
            d.commitments.any((c) => c.categoryId == value.id))) {
      throw const FormatException(
        'Le type d’une catégorie utilisée ne peut pas être modifié.',
      );
    }
    if (d.categories.any(
      (c) =>
          c.id != value.id &&
          c.name.trim().toLowerCase() == value.name.trim().toLowerCase(),
    )) {
      throw const FormatException('Ce nom de catégorie existe déjà.');
    }
    return d.copyWith(
      categories: [...d.categories.where((e) => e.id != value.id), value],
      transactions: previous == null
          ? d.transactions
          : [
              for (final t in d.transactions)
                if (t.categoryId != value.id)
                  t
                else
                  TransactionModel.fromJson({
                    ...t.toJson(),
                    'titheEligibleOverride':
                        t.titheEligibleOverride ?? previous.titheEligible,
                    'essentialOverride':
                        t.essentialOverride ?? previous.essential,
                    'fixedOverride': t.fixedOverride ?? previous.fixed,
                  }),
            ],
    );
  });
  Future<void> saveReview(ReviewModel value) => mutate(
    (d) => d.copyWith(
      reviews: [...d.reviews.where((e) => e.id != value.id), value],
    ),
  );
  Future<void> saveDocument(DocumentModel document) => mutate(
    (data) => data.copyWith(
      documents: [
        ...data.documents.where((d) => d.id != document.id),
        document,
      ],
    ),
  );

  Future<void> deleteDocument(String id) => mutate(
    (data) => data.copyWith(
      documents: data.documents.where((d) => d.id != id).toList(),
    ),
  );
  Future<void> saveSettings(SettingsModel value) async {
    await mutate((d) => d.copyWith(settings: value));
    await configureBackgroundSync(value.backgroundSyncEnabled);
  }

  Future<void> replace(FinanceData value, {String? expectedProfileId}) =>
      mutate((_) {
        if (expectedProfileId != null &&
            ref.read(sessionControllerProvider).value?.activeProfile?.id !=
                expectedProfileId) {
          throw const FormatException(
            'Le profil a changé. Recommencez la confirmation.',
          );
        }
        return value;
      });
}
