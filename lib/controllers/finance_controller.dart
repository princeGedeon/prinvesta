import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/formatters.dart';
import '../models/finance_data.dart';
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

  Future<void> saveTransaction(TransactionModel transaction) => mutate((d) {
    final category = d.category(transaction.categoryId);
    final frozen = TransactionModel.fromJson({
      ...transaction.toJson(),
      'titheEligibleOverride':
          transaction.titheEligibleOverride ?? category.titheEligible,
      'essentialOverride': transaction.essentialOverride ?? category.essential,
      'fixedOverride': transaction.fixedOverride ?? category.fixed,
    });
    return d.copyWith(
      transactions: [
        ...d.transactions.where((t) => t.id != transaction.id),
        frozen,
      ],
    );
  });
  Future<void> deleteTransaction(String id) => mutate(
    (d) => d.copyWith(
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
      plannedOperations: d.plannedOperations.where((e) => e.id != id).toList(),
    ),
  );
  Future<void> confirmPlannedOccurrence(
    PlannedOperationModel plan,
    DateTime occurrence,
  ) => mutate((d) {
    final category = d.category(plan.categoryId);
    final account = d.account(plan.accountId);
    final service = const FinanceService();
    final amount = service.convert(
      d,
      plan.amount,
      Currency.xof,
      account.currency,
    );
    if (amount == 0) {
      throw const FormatException(
        'Le montant planifié est trop petit pour ce compte.',
      );
    }
    final transaction = TransactionModel(
      id: const Uuid().v4(),
      date: DateTime(occurrence.year, occurrence.month, occurrence.day),
      categoryId: plan.categoryId,
      accountId: plan.accountId,
      amount: amount,
      payment: 'Virement',
      note: plan.note,
      essentialOverride: category.essential,
      fixedOverride: category.fixed,
      titheEligibleOverride: category.titheEligible,
    );
    final updated = plan.copyWith(
      confirmedKeys: {...plan.confirmedKeys, plan.occurrenceKey(occurrence)},
      active: plan.recurrence == PlanRecurrence.once ? false : plan.active,
    );
    return d.copyWith(
      transactions: [...d.transactions, transaction],
      plannedOperations: [
        for (final p in d.plannedOperations)
          if (p.id == plan.id) updated else p,
      ],
    );
  });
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
  Future<void> saveSettings(SettingsModel value) =>
      mutate((d) => d.copyWith(settings: value));
  Future<void> replace(FinanceData value) => mutate((_) => value);
}
