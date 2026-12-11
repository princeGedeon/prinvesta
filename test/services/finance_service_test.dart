import 'package:flutter_test/flutter_test.dart';
import 'package:prinvesta/models/finance_data.dart';
import 'package:prinvesta/services/finance_service.dart';

import '../helpers/fixtures.dart';

void main() {
  const service = FinanceService();
  final month = DateTime(2026, 1);
  test('74 catégories du classeur, plus le transfert interne', () {
    final data = fixture();
    expect(data.categories.length, 75);
    expect(data.categories.map((c) => c.id).toSet().length, 75);
  });
  test('l’épargne est un transfert patrimonial et non une consommation', () {
    var data = fixture();
    data = data.copyWith(
      transactions: [
        operation(
          data,
          'saving',
          OperationType.savings,
          50000,
          destination: 'savings',
        ),
      ],
    );
    service.validate(data);
    final summary = service.summarize(data, month);
    expect(summary.expenses, 0);
    expect(summary.savings, 50000);
    expect(summary.cash, 450000);
    expect(summary.netWorth, 500000);
    expect(
      service.accountBalance(
        data,
        data.accounts.last,
        service.endOfMonth(month),
      ),
      50000,
    );
  });
  test('un retrait réduit l’épargne sans créer un revenu', () {
    var data = fixture();
    data = data.copyWith(
      transactions: [
        operation(
          data,
          'deposit',
          OperationType.savings,
          50000,
          destination: 'savings',
        ),
        operation(
          data,
          'withdraw',
          OperationType.savings,
          -20000,
          destination: 'savings',
        ),
      ],
    );
    service.validate(data);
    final s = service.summarize(data, month);
    expect(s.income, 0);
    expect(s.savings, 30000);
    expect(s.cash, 470000);
    expect(s.netWorth, 500000);
  });
  test('un prêt et son remboursement ne sont pas un revenu', () {
    var data = fixture();
    final loan = CommitmentModel(
      id: 'loan',
      name: 'Koffi',
      type: CommitmentType.loan,
      categoryId: category(data, OperationType.loan),
      startDate: month,
    );
    data = data.copyWith(
      commitments: [loan],
      transactions: [
        operation(
          data,
          'loan-out',
          OperationType.loan,
          50000,
          commitmentId: loan.id,
        ),
        operation(
          data,
          'loan-in',
          OperationType.loanRepayment,
          20000,
          commitmentId: loan.id,
        ),
      ],
    );
    service.validate(data);
    final s = service.summarize(data, month);
    expect(s.income, 0);
    expect(s.receivables, 30000);
    expect(s.netWorth, 500000);
  });
  test('les totaux historiques excluent les remboursements futurs', () {
    var data = fixture();
    final loan = CommitmentModel(
      id: 'loan',
      name: 'Koffi',
      type: CommitmentType.loan,
      categoryId: category(data, OperationType.loan),
      startDate: month,
    );
    data = data.copyWith(
      commitments: [loan],
      transactions: [
        operation(
          data,
          'loan',
          OperationType.loan,
          50000,
          commitmentId: loan.id,
        ),
        operation(
          data,
          'repay',
          OperationType.loanRepayment,
          20000,
          commitmentId: loan.id,
          date: DateTime(2026, 2, 10),
        ),
      ],
    );
    expect(service.summarize(data, month).receivables, 50000);
    expect(service.summarize(data, DateTime(2026, 2)).receivables, 30000);
  });
  test('les taux de dîme sont historisés et les arrondis sont mensuels', () {
    var data = fixture();
    data = data.copyWith(
      settings: SettingsModel(
        startDate: month,
        titheRules: [
          TitheRule(from: month, basisPoints: 1000),
          TitheRule(from: DateTime(2026, 2), basisPoints: 500),
        ],
      ),
      transactions: [
        operation(data, 'income1', OperationType.income, 101),
        operation(data, 'income2', OperationType.income, 104),
        operation(
          data,
          'income3',
          OperationType.income,
          100000,
          date: DateTime(2026, 2, 10),
        ),
      ],
    );
    expect(service.summarize(data, month).donationTheoretical, 21);
    expect(
      service.summarize(data, DateTime(2026, 2)).donationTheoretical,
      5000,
    );
    expect(service.summarize(data, DateTime(2026, 2)).donationDue, 5021);
  });
  test('dons versés une seule fois et avances reportées', () {
    var data = fixture();
    data = data.copyWith(
      transactions: [
        operation(data, 'income', OperationType.income, 100000),
        operation(data, 'gift', OperationType.donation, 15000),
        operation(
          data,
          'next-income',
          OperationType.income,
          100000,
          date: DateTime(2026, 2, 10),
        ),
      ],
    );
    expect(service.summarize(data, month).donationDue, 0);
    expect(service.summarize(data, DateTime(2026, 2)).donationDue, 5000);
  });
  test('un revenu exclu ne crée pas de réserve de dîme', () {
    var data = fixture();
    final gift = data.categories.firstWhere(
      (c) => c.name == 'Revenu · Cadeau reçu',
    );
    data = data.copyWith(
      transactions: [
        TransactionModel(
          id: 'gift',
          date: DateTime(2026, 1, 2),
          categoryId: gift.id,
          accountId: 'bank',
          amount: 100000,
        ),
      ],
    );
    expect(service.summarize(data, month).donationDue, 0);
  });
  test('cinq échéances hebdomadaires et aucun versement avant le début', () {
    final data = fixture();
    final c = CommitmentModel(
      id: 'tontine',
      name: 'Tontine',
      type: CommitmentType.tontine,
      categoryId: category(data, OperationType.tontineContribution),
      startDate: DateTime(2026, 1, 2),
      frequency: Frequency.weekly,
      amount: 5000,
    );
    expect(service.occurrences(c, month).map((d) => d.day), [2, 9, 16, 23, 30]);
    expect(service.planned(data, c, month), 25000);
    expect(service.planned(data, c, DateTime(2025, 12)), 0);
  });
  test('échéance du 31 ramenée au dernier jour de février', () {
    final data = fixture();
    final c = CommitmentModel(
      id: 'rent',
      name: 'Loyer',
      type: CommitmentType.fixedCharge,
      categoryId: category(data, OperationType.expense),
      startDate: DateTime(2026, 1, 31),
      amount: 100000,
    );
    expect(service.occurrences(c, DateTime(2026, 2)).single.day, 28);
    expect(service.occurrences(c, DateTime(2026, 3)).single.day, 31);
  });
  test('la réserve essentielle ne déduit pas deux fois une charge fixe', () {
    var data = fixture();
    final id = category(data, OperationType.expense);
    data = data.copyWith(
      commitments: [
        CommitmentModel(
          id: 'rent',
          name: 'Loyer',
          type: CommitmentType.fixedCharge,
          categoryId: id,
          startDate: month,
          amount: 100000,
        ),
      ],
      budgets: [BudgetModel(categoryId: id, month: month, amount: 100000)],
    );
    final s = service.summarize(data, month);
    expect(s.reserved, 100000);
    expect(s.available, 400000);
  });
  test('la mensualité de dette est plafonnée au capital restant', () {
    var data = fixture();
    final debt = CommitmentModel(
      id: 'debt',
      name: 'Tante Rose',
      type: CommitmentType.debt,
      categoryId: category(data, OperationType.debtRepayment),
      startDate: DateTime(2025, 12, 1),
      openingBalance: 10000,
      amount: 25000,
    );
    data = data.copyWith(commitments: [debt]);
    expect(service.remaining(data, debt, month), 10000);
  });
  test('un transfert sans second compte est refusé', () {
    final data = fixture();
    expect(
      () => service.validate(
        data.copyWith(
          transactions: [
            operation(data, 'invalid', OperationType.transfer, 10000),
          ],
        ),
      ),
      throwsFormatException,
    );
  });
  test('les identifiants dupliqués sont refusés', () {
    final data = fixture();
    final t = operation(data, 'duplicate', OperationType.income, 10000);
    expect(
      () => service.validate(data.copyWith(transactions: [t, t])),
      throwsFormatException,
    );
  });
  test('les échéances automatiques sont rattrapées sans doublon', () {
    var data = fixture();
    final categoryId = category(data, OperationType.expense);
    final automatic = PlannedOperationModel(
      id: 'rent',
      categoryId: categoryId,
      accountId: 'bank',
      amount: 50000,
      date: DateTime(2026, 1, 5),
      recurrence: PlanRecurrence.monthly,
      actionMode: PlanActionMode.automatic,
    );
    final manual = automatic.copyWith(
      id: 'manual',
      actionMode: PlanActionMode.manual,
    );
    final notify = automatic.copyWith(
      id: 'notify',
      actionMode: PlanActionMode.notification,
    );
    data = data.copyWith(plannedOperations: [automatic, manual, notify]);
    final first = service.autoPostDuePlans(data, DateTime(2026, 2, 10));
    expect(first.posted, 2);
    expect(first.changed, isTrue);
    expect(
      first.data.transactions.map((t) => t.id),
      containsAll(['plan-rent-2026-01', 'plan-rent-2026-02']),
    );
    expect(
      first.data.plannedOperations
          .firstWhere((p) => p.id == 'rent')
          .confirmedKeys,
      {'2026-01', '2026-02'},
    );
    expect(
      first.data.plannedOperations
          .firstWhere((p) => p.id == 'manual')
          .confirmedKeys,
      isEmpty,
    );
    expect(
      first.data.plannedOperations
          .firstWhere((p) => p.id == 'notify')
          .confirmedKeys,
      isEmpty,
    );

    final second = service.autoPostDuePlans(first.data, DateTime(2026, 2, 10));
    expect(second.posted, 0);
    expect(second.changed, isFalse);
    expect(second.data.transactions.length, first.data.transactions.length);
  });
  test('une opération déjà écrite est marquée sans être dupliquée', () {
    var data = fixture();
    final plan = PlannedOperationModel(
      id: 'once',
      categoryId: category(data, OperationType.expense),
      accountId: 'bank',
      amount: 10000,
      date: DateTime(2026, 1, 5),
      actionMode: PlanActionMode.automatic,
    );
    data = data.copyWith(
      plannedOperations: [plan],
      transactions: [
        TransactionModel(
          id: 'plan-once-2026-01-05',
          date: DateTime(2026, 1, 5),
          categoryId: plan.categoryId,
          accountId: plan.accountId,
          amount: 10000,
          plannedOperationId: plan.id,
          plannedOccurrenceKey: '2026-01-05',
        ),
      ],
    );
    final result = service.autoPostDuePlans(data, DateTime(2026, 1, 20));
    expect(result.posted, 0);
    expect(result.changed, isTrue);
    expect(result.data.transactions.length, 1);
    expect(result.data.plannedOperations.single.active, isFalse);
    expect(result.data.plannedOperations.single.confirmedKeys, {'2026-01-05'});
  });
}
