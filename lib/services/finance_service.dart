import 'dart:math' as math;

import '../core/formatters.dart';
import '../models/finance_data.dart';
import 'document_service.dart';

class FinanceSummary {
  const FinanceSummary({
    required this.income,
    required this.expenses,
    required this.family,
    required this.donations,
    required this.savings,
    required this.donationTheoretical,
    required this.donationDue,
    required this.cash,
    required this.reserved,
    required this.available,
    required this.receivables,
    required this.debts,
    required this.netWorth,
    required this.reserves,
  });
  final int income,
      expenses,
      family,
      donations,
      savings,
      donationTheoretical,
      donationDue;
  final int cash, reserved, available, receivables, debts, netWorth;
  final Map<String, int> reserves;
}

class PlannedOccurrence {
  const PlannedOccurrence(this.plan, this.date);
  final PlannedOperationModel plan;
  final DateTime date;
}

/// Moteur pur : aucune dépendance Flutter, SQLite ou notification.
class FinanceService {
  const FinanceService();
  DateTime endOfMonth(DateTime month) => DateTime(
    month.year,
    month.month + 1,
  ).subtract(const Duration(microseconds: 1));
  Iterable<TransactionModel> inMonth(FinanceData data, DateTime month) =>
      data.transactions.where((t) => sameMonth(t.date, month));

  /// Échéances planifiées du mois, sans jamais les compter dans le solde.
  List<PlannedOccurrence> plannedInMonth(FinanceData data, DateTime month) {
    final result = <PlannedOccurrence>[];
    for (final plan in data.plannedOperations) {
      final date = plan.occurrenceIn(month);
      if (date != null) result.add(PlannedOccurrence(plan, date));
    }
    result.sort((a, b) => a.date.compareTo(b.date));
    return result;
  }

  int plannedIncome(FinanceData data, DateTime month) =>
      plannedInMonth(data, month)
          .where((e) => data.category(e.plan.categoryId).type.incoming)
          .fold(0, (sum, e) => sum + e.plan.amount);

  int plannedExpense(FinanceData data, DateTime month) =>
      plannedInMonth(data, month)
          .where((e) => !data.category(e.plan.categoryId).type.incoming)
          .fold(0, (sum, e) => sum + e.plan.amount);

  String plannedTransactionId(String planId, String occurrenceKey) =>
      'plan-$planId-$occurrenceKey';

  /// Toutes les échéances automatiques arrivées à terme, y compris les mois
  /// oubliés. Utilisé au démarrage, au retour dans l'app et par le worker
  /// Android.
  List<PlannedOccurrence> duePlannedOccurrences(
    FinanceData data,
    DateTime now,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    final lastMonth = DateTime(now.year, now.month);
    final due = <PlannedOccurrence>[];
    for (final plan in data.plannedOperations) {
      if (!plan.active || plan.actionMode != PlanActionMode.automatic) continue;
      var cursor = DateTime(plan.date.year, plan.date.month);
      var guard = 0;
      while (!cursor.isAfter(lastMonth) && guard++ < 600) {
        final occurrence = plan.occurrenceIn(cursor);
        if (occurrence != null && !occurrence.isAfter(today)) {
          due.add(PlannedOccurrence(plan, occurrence));
        }
        cursor = DateTime(cursor.year, cursor.month + 1);
      }
    }
    due.sort((a, b) => a.date.compareTo(b.date));
    return due;
  }

  /// Crée l'opération réelle d'une échéance et marque la planification comme
  /// comptabilisée. L'identifiant est déterministe : une double exécution
  /// (démarrage + worker Android) ne peut pas créer deux opérations.
  FinanceData postPlannedOccurrence(
    FinanceData data,
    PlannedOperationModel plan,
    DateTime occurrence,
  ) {
    final key = plan.occurrenceKey(occurrence);
    final transactionId = plannedTransactionId(plan.id, key);
    final alreadyPosted = data.transactions.any(
      (t) =>
          t.id == transactionId ||
          (t.plannedOperationId == plan.id && t.plannedOccurrenceKey == key),
    );
    var next = data;
    if (!alreadyPosted) {
      final category = data.category(plan.categoryId);
      final account = data.account(plan.accountId);
      final converted = convert(
        data,
        plan.amount,
        Currency.xof,
        account.currency,
      );
      final transaction = TransactionModel(
        id: transactionId,
        date: DateTime(occurrence.year, occurrence.month, occurrence.day),
        categoryId: plan.categoryId,
        accountId: plan.accountId,
        amount: converted == 0 ? 1 : converted,
        payment: 'Virement',
        note: plan.note,
        plannedOperationId: plan.id,
        plannedOccurrenceKey: key,
        essentialOverride: category.essential,
        fixedOverride: category.fixed,
        titheEligibleOverride: category.titheEligible,
      );
      next = data.copyWith(transactions: [...data.transactions, transaction]);
    }
    return next.copyWith(
      plannedOperations: [
        for (final p in next.plannedOperations)
          if (p.id == plan.id)
            p.copyWith(
              confirmedKeys: {...p.confirmedKeys, key},
              active: p.recurrence == PlanRecurrence.once ? false : p.active,
            )
          else
            p,
      ],
    );
  }

  ({FinanceData data, int posted, bool changed}) autoPostDuePlans(
    FinanceData data,
    DateTime now,
  ) {
    var next = data;
    var posted = 0;
    var changed = false;
    for (final due in duePlannedOccurrences(data, now)) {
      final plan = next.plannedOperations
          .where((p) => p.id == due.plan.id)
          .firstOrNull;
      if (plan == null) continue;
      final key = plan.occurrenceKey(due.date);
      final before = next.transactions.length;
      next = postPlannedOccurrence(next, plan, due.date);
      if (next.transactions.length > before) posted++;
      if (next.transactions.length > before ||
          !plan.confirmedKeys.contains(key)) {
        changed = true;
      }
    }
    return (data: next, posted: posted, changed: changed);
  }

  /// Taux de conversion d'une devise vers la devise de référence (FCFA).
  double rateToBase(FinanceData data, Currency currency) => switch (currency) {
    Currency.xof => 1,
    Currency.eur => data.settings.eurRate,
    Currency.usd => data.settings.usdRate,
  };

  /// Convertit des unités mineures d'une devise vers le FCFA.
  int amountToBase(FinanceData data, int amount, Currency from) {
    if (from == Currency.xof) return amount;
    return (amount / from.factor * rateToBase(data, from)).round();
  }

  /// Convertit un montant d'une devise vers une autre.
  int convert(FinanceData data, int amount, Currency from, Currency to) {
    if (from == to) return amount;
    final base = amountToBase(data, amount, from);
    if (to == Currency.xof) return base;
    return (base / rateToBase(data, to) * to.factor).round();
  }

  /// Convertit une valeur interne (FCFA) vers la devise principale affichée.
  int baseToDisplay(FinanceData data, int amount) =>
      convert(data, amount, Currency.xof, data.settings.defaultCurrency);

  /// Convertit une valeur saisie dans la devise principale vers l'unité
  /// interne (FCFA) utilisée par les budgets et les engagements.
  int displayToBase(FinanceData data, int amount) =>
      convert(data, amount, data.settings.defaultCurrency, Currency.xof);

  /// Formate une valeur interne dans la devise principale de l'utilisateur.
  String moneyBase(FinanceData data, num amount) => money(
    baseToDisplay(data, amount.round()),
    currency: data.settings.defaultCurrency,
  );

  /// Montant d'une opération, ramené dans la devise de référence.
  int transactionToBase(FinanceData data, TransactionModel t) =>
      amountToBase(data, t.amount, data.account(t.accountId).currency);

  int total(FinanceData data, DateTime month, OperationType type) =>
      inMonth(data, month)
          .where((t) => data.category(t.categoryId).type == type)
          .fold(0, (s, t) => s + transactionToBase(data, t));
  int spent(FinanceData data, String categoryId, DateTime month) =>
      inMonth(data, month)
          .where((t) => t.categoryId == categoryId)
          .fold(0, (s, t) => s + transactionToBase(data, t));
  int budget(FinanceData data, String categoryId, DateTime month) => data
      .budgets
      .where((b) => b.categoryId == categoryId && sameMonth(b.month, month))
      .fold(0, (s, b) => s + b.amount);

  int accountBalance(FinanceData data, AccountModel account, DateTime asOf) {
    if (account.openingDate.isAfter(asOf)) return 0;
    var balance = account.openingBalance;
    for (final t in data.transactions) {
      if (!t.date.isAfter(account.openingDate) || t.date.isAfter(asOf)) {
        continue;
      }
      final type = data.category(t.categoryId).type;
      if (t.accountId == account.id) {
        balance += type.incoming ? t.amount : -t.amount;
      }
      if (t.destinationAccountId == account.id) {
        final source = data.account(t.accountId).currency;
        balance += convert(data, t.amount, source, account.currency);
      }
    }
    return balance;
  }

  /// Solde d'un compte ramené en FCFA pour les agrégats.
  int accountBalanceToBase(
    FinanceData data,
    AccountModel account,
    DateTime asOf,
  ) =>
      amountToBase(data, accountBalance(data, account, asOf), account.currency);

  int theoreticalDonations(
    FinanceData data,
    DateTime through, {
    DateTime? from,
  }) {
    final bases = <String, int>{};
    final rates = <String, int>{};
    for (final t in data.transactions) {
      if (t.date.isAfter(through) ||
          t.date.isBefore(from ?? data.settings.startDate)) {
        continue;
      }
      final c = data.category(t.categoryId);
      if (c.type != OperationType.income ||
          !(t.titheEligibleOverride ?? c.titheEligible)) {
        continue;
      }
      final rate = data.settings.rateAt(t.date);
      final key = '${t.date.year}-${t.date.month}-$rate';
      final amount = transactionToBase(data, t);
      bases.update(key, (v) => v + amount, ifAbsent: () => amount);
      rates[key] = rate;
    }
    return bases.entries.fold(
      0,
      (s, e) => s + (e.value * rates[e.key]! + 5000) ~/ 10000,
    );
  }

  List<DateTime> occurrences(CommitmentModel c, DateTime month) {
    if (!c.active) return [];
    final start = monthOf(month), end = endOfMonth(month);
    if (c.startDate.isAfter(end)) return [];
    if (c.frequency == Frequency.once) {
      return sameMonth(c.startDate, month) ? [c.startDate] : [];
    }
    if (c.frequency == Frequency.daily || c.frequency == Frequency.weekly) {
      final step = c.frequency == Frequency.daily ? 1 : 7;
      var d = DateTime(c.startDate.year, c.startDate.month, c.startDate.day);
      if (d.isBefore(start)) {
        final days = start.difference(d).inDays;
        d = DateTime(
          d.year,
          d.month,
          d.day + ((days + step - 1) ~/ step) * step,
        );
      }
      final result = <DateTime>[];
      while (!d.isAfter(end)) {
        result.add(d);
        d = DateTime(d.year, d.month, d.day + step);
      }
      return result;
    }
    final delta =
        (month.year - c.startDate.year) * 12 + month.month - c.startDate.month;
    if (delta < 0 || delta % c.frequency.monthStep != 0) return [];
    return [
      DateTime(
        month.year,
        month.month,
        math.min(c.startDate.day, DateTime(month.year, month.month + 1, 0).day),
      ),
    ];
  }

  Iterable<TransactionModel> movements(
    FinanceData data,
    CommitmentModel c,
    DateTime through,
  ) => data.transactions.where((t) {
    if (t.date.isAfter(through)) return false;
    if (t.commitmentId != null) return t.commitmentId == c.id;
    if (c.type == CommitmentType.loan ||
        c.type == CommitmentType.debt ||
        c.type == CommitmentType.tontine) {
      return false;
    }
    return t.categoryId == c.categoryId &&
        data.commitments
                .where((e) => e.categoryId == c.categoryId && e.type == c.type)
                .length ==
            1;
  });

  int outstanding(FinanceData data, CommitmentModel c, DateTime through) {
    if (c.startDate.isAfter(through)) return 0;
    var result = c.openingBalance;
    for (final t in movements(data, c, through)) {
      final type = data.category(t.categoryId).type;
      final amount = transactionToBase(data, t);
      result += switch (c.type) {
        CommitmentType.loan =>
          type == OperationType.loan
              ? amount
              : type == OperationType.loanRepayment
              ? -amount
              : 0,
        CommitmentType.debt =>
          type == OperationType.borrowing
              ? amount
              : type == OperationType.debtRepayment
              ? -amount
              : 0,
        CommitmentType.tontine =>
          type == OperationType.tontineContribution
              ? amount
              : type == OperationType.tontineReceipt
              ? -amount
              : 0,
        CommitmentType.savingsGoal =>
          type == OperationType.savings ? amount : 0,
        CommitmentType.fixedCharge => 0,
      };
    }
    return result;
  }

  int paidThisMonth(
    FinanceData data,
    CommitmentModel c,
    DateTime month,
  ) => movements(data, c, endOfMonth(month))
      .where(
        (t) =>
            sameMonth(t.date, month) &&
            switch (c.type) {
              CommitmentType.loan =>
                data.category(t.categoryId).type == OperationType.loanRepayment,
              CommitmentType.debt =>
                data.category(t.categoryId).type == OperationType.debtRepayment,
              CommitmentType.tontine =>
                data.category(t.categoryId).type ==
                    OperationType.tontineContribution,
              _ => true,
            },
      )
      .fold(0, (s, t) => s + transactionToBase(data, t));

  int planned(FinanceData data, CommitmentModel c, DateTime month) {
    if (c.type == CommitmentType.loan || !c.active) return 0;
    var amount = c.amount * occurrences(c, month).length;
    if (c.type == CommitmentType.debt) {
      final opening = outstanding(
        data,
        c,
        monthOf(month).subtract(const Duration(microseconds: 1)),
      );
      final borrowed = movements(data, c, endOfMonth(month))
          .where(
            (t) =>
                sameMonth(t.date, month) &&
                data.category(t.categoryId).type == OperationType.borrowing,
          )
          .fold(0, (s, t) => s + transactionToBase(data, t));
      final initialThisMonth = sameMonth(c.startDate, month)
          ? c.openingBalance
          : 0;
      amount = math.min(
        amount,
        math.max(0, opening + borrowed + initialThisMonth),
      );
    }
    return amount;
  }

  int remaining(FinanceData data, CommitmentModel c, DateTime month) =>
      math.max(0, planned(data, c, month) - paidThisMonth(data, c, month));

  FinanceSummary summarize(FinanceData data, DateTime month) {
    final through = endOfMonth(month);
    final income = total(data, month, OperationType.income);
    final donationBaseStart = data.settings.carryDonations
        ? data.settings.startDate
        : monthOf(month);
    final donationTheoretical = theoreticalDonations(
      data,
      through,
      from: monthOf(month),
    );
    final donationsPaid = data.transactions
        .where(
          (t) =>
              !t.date.isAfter(through) &&
              !t.date.isBefore(donationBaseStart) &&
              data.category(t.categoryId).type == OperationType.donation,
        )
        .fold(0, (s, t) => s + transactionToBase(data, t));
    final openingDue =
        data.settings.carryDonations ||
            sameMonth(month, data.settings.startDate)
        ? data.settings.openingDonationDue
        : 0;
    final donationDue = math.max(
      0,
      openingDue +
          theoreticalDonations(data, through, from: donationBaseStart) -
          donationsPaid,
    );
    var cash = 0, accountAssets = 0;
    for (final a in data.accounts) {
      final b = accountBalanceToBase(data, a, through);
      accountAssets += b;
      if (!a.isSavings) cash += b;
    }
    final reserves = <String, int>{'Dîme et dons à verser': donationDue};
    for (final type in [
      CommitmentType.fixedCharge,
      CommitmentType.tontine,
      CommitmentType.debt,
    ]) {
      reserves[type.label] = data.commitments
          .where((c) => c.type == type)
          .fold(0, (s, c) => s + remaining(data, c, month));
    }
    var savingReserve = 0, essentialReserve = 0;
    final fixedCategoryIds = data.commitments
        .where((c) => c.type == CommitmentType.fixedCharge && c.active)
        .map((c) => c.categoryId)
        .toSet();
    for (final c in data.categories) {
      final left = math.max(
        0,
        budget(data, c.id, month) - spent(data, c.id, month),
      );
      if (c.type == OperationType.savings) {
        final hasBudget = data.budgets.any(
          (b) => b.categoryId == c.id && sameMonth(b.month, month),
        );
        savingReserve += hasBudget
            ? left
            : data.commitments
                  .where(
                    (e) =>
                        e.type == CommitmentType.savingsGoal &&
                        e.categoryId == c.id,
                  )
                  .fold(0, (s, e) => s + remaining(data, e, month));
      } else if (c.type.consumption &&
          c.essential &&
          !fixedCategoryIds.contains(c.id)) {
        essentialReserve += left;
      }
    }
    // Une enveloppe sans fiche reste une promesse, même sans calendrier détaillé.
    for (final (operation, contractType, label) in [
      (
        OperationType.tontineContribution,
        CommitmentType.tontine,
        'Tontines sans fiche',
      ),
      (OperationType.debtRepayment, CommitmentType.debt, 'Dettes sans fiche'),
      (OperationType.loan, CommitmentType.loan, 'Prêts prévus'),
    ]) {
      final extra = data.categories
          .where(
            (c) =>
                c.type == operation &&
                (operation == OperationType.loan ||
                    !data.commitments.any(
                      (e) =>
                          e.type == contractType &&
                          e.categoryId == c.id &&
                          e.active,
                    )),
          )
          .fold(
            0,
            (s, c) =>
                s +
                math.max(
                  0,
                  budget(data, c.id, month) - spent(data, c.id, month),
                ),
          );
      if (extra > 0) reserves[label] = extra;
    }
    reserves['Épargne prévue non versée'] = savingReserve;
    reserves['Enveloppes essentielles'] = essentialReserve;
    final reserved = reserves.values.fold(0, (s, n) => s + n);
    final receivables = data.commitments
        .where((c) => c.type == CommitmentType.loan)
        .fold(0, (s, c) => s + outstanding(data, c, through));
    final debts = data.commitments
        .where((c) => c.type == CommitmentType.debt)
        .fold(0, (s, c) => s + outstanding(data, c, through));
    final tontines = data.commitments
        .where((c) => c.type == CommitmentType.tontine)
        .fold(0, (s, c) => s + outstanding(data, c, through));
    return FinanceSummary(
      income: income,
      expenses: total(data, month, OperationType.expense),
      family: total(data, month, OperationType.family),
      donations: total(data, month, OperationType.donation),
      savings: total(data, month, OperationType.savings),
      donationTheoretical: donationTheoretical,
      donationDue: donationDue,
      cash: cash,
      reserved: reserved,
      available: cash - reserved,
      receivables: receivables,
      debts: debts,
      netWorth: accountAssets + receivables + tontines - debts,
      reserves: Map.unmodifiable(reserves),
    );
  }

  void validate(FinanceData data) {
    DocumentService.validate(data);
    final organization = data.settings.organization;
    if (organization.name.length > 150 ||
        organization.address.length > 1000 ||
        organization.registration.length > 150 ||
        organization.logoBase64.length > 750000) {
      throw const FormatException(
        'Identité du profil ou logo trop volumineux.',
      );
    }
    void unique(Iterable<String> ids, String label) {
      final values = ids.toList();
      if (values.toSet().length != values.length ||
          values.any((e) => e.isEmpty)) {
        throw FormatException('$label : identifiants invalides ou dupliqués.');
      }
    }

    unique(data.accounts.map((e) => e.id), 'Comptes');
    unique(data.categories.map((e) => e.id), 'Catégories');
    unique(data.transactions.map((e) => e.id), 'Opérations');
    unique(data.commitments.map((e) => e.id), 'Engagements');
    unique(data.budgets.map((e) => e.id), 'Budgets');
    unique(data.plannedOperations.map((e) => e.id), 'Planifications');
    unique(data.reviews.map((e) => e.id), 'Bilans');
    final accounts = data.accounts.map((e) => e.id).toSet();
    final categories = data.categories.map((e) => e.id).toSet();
    final contracts = {for (final c in data.commitments) c.id: c};
    if (accounts.isEmpty || categories.isEmpty) {
      throw const FormatException(
        'Le profil doit contenir au moins un compte et une catégorie.',
      );
    }
    bool validDate(DateTime d) => d.year >= 2000 && d.year <= 2100;
    if (!validDate(data.settings.startDate) ||
        data.accounts.any(
          (a) =>
              !validDate(a.openingDate) ||
              a.name.trim().isEmpty ||
              a.openingBalance.abs() > 9000000000000,
        ) ||
        data.categories.any(
          (c) => c.name.trim().isEmpty || c.section.trim().isEmpty,
        )) {
      throw const FormatException(
        'Compte, catégorie ou date de début invalide.',
      );
    }
    for (final b in data.budgets) {
      if (!categories.contains(b.categoryId) || b.amount < 0) {
        throw const FormatException('Budget invalide.');
      }
    }
    for (final p in data.plannedOperations) {
      if (!categories.contains(p.categoryId) ||
          !accounts.contains(p.accountId) ||
          p.amount <= 0 ||
          !validDate(p.date) ||
          (p.endDate != null &&
              (!validDate(p.endDate!) || p.endDate!.isBefore(p.date)))) {
        throw const FormatException('Planification invalide.');
      }
      if (![
        OperationType.income,
        OperationType.expense,
        OperationType.donation,
        OperationType.family,
      ].contains(data.category(p.categoryId).type)) {
        throw const FormatException(
          'Cette catégorie ne peut pas être planifiée directement.',
        );
      }
    }
    for (final c in data.commitments) {
      if (!categories.contains(c.categoryId) ||
          c.amount < 0 ||
          c.targetAmount < 0 ||
          c.members < 1 ||
          c.rank < 1 ||
          c.rank > c.members ||
          !validDate(c.startDate) ||
          c.name.trim().isEmpty ||
          (c.dueDate != null &&
              (!validDate(c.dueDate!) || c.dueDate!.isBefore(c.startDate)))) {
        throw const FormatException('Engagement invalide.');
      }
      final expected = switch (c.type) {
        CommitmentType.fixedCharge => OperationType.expense,
        CommitmentType.savingsGoal => OperationType.savings,
        CommitmentType.tontine => OperationType.tontineContribution,
        CommitmentType.loan => OperationType.loan,
        CommitmentType.debt => OperationType.debtRepayment,
      };
      if (data.category(c.categoryId).type != expected) {
        throw const FormatException('Catégorie incompatible avec cette fiche.');
      }
    }
    for (final t in data.transactions) {
      if (!categories.contains(t.categoryId) ||
          !accounts.contains(t.accountId)) {
        throw const FormatException('Compte ou catégorie introuvable.');
      }
      final type = data.category(t.categoryId).type;
      if (!validDate(t.date)) {
        throw const FormatException('Date d’opération invalide.');
      }
      if (t.amount == 0 ||
          t.amount.abs() > 9000000000000 ||
          (t.amount < 0 && type != OperationType.savings)) {
        throw const FormatException('Montant invalide.');
      }
      if ((type == OperationType.transfer || type == OperationType.savings) &&
          (t.destinationAccountId == null ||
              !accounts.contains(t.destinationAccountId) ||
              t.destinationAccountId == t.accountId)) {
        throw const FormatException(
          'Choisissez deux comptes différents pour ce mouvement.',
        );
      }
      if (type != OperationType.transfer &&
          type != OperationType.savings &&
          t.destinationAccountId != null) {
        throw const FormatException('Compte destinataire non autorisé.');
      }
      if (type == OperationType.savings &&
          (!data.accounts
                  .firstWhere((a) => a.id == t.destinationAccountId)
                  .isSavings ||
              data.accounts.firstWhere((a) => a.id == t.accountId).isSavings)) {
        throw const FormatException(
          'Un versement d’épargne relie un compte courant à un compte épargne.',
        );
      }
      if (type.needsCommitment && !contracts.containsKey(t.commitmentId)) {
        throw const FormatException(
          'Choisissez la fiche de prêt, dette ou tontine.',
        );
      }
      if (t.commitmentId != null) {
        final c = contracts[t.commitmentId];
        if (c == null) throw const FormatException('Engagement introuvable.');
        final expected = switch (type) {
          OperationType.loan ||
          OperationType.loanRepayment => CommitmentType.loan,
          OperationType.borrowing ||
          OperationType.debtRepayment => CommitmentType.debt,
          OperationType.tontineContribution ||
          OperationType.tontineReceipt => CommitmentType.tontine,
          OperationType.savings => CommitmentType.savingsGoal,
          _ => CommitmentType.fixedCharge,
        };
        if (c.type != expected) {
          throw const FormatException(
            'La fiche ne correspond pas au type d’opération.',
          );
        }
        if ((type == OperationType.savings || type == OperationType.expense) &&
            c.categoryId != t.categoryId) {
          throw const FormatException(
            'La catégorie ne correspond pas à la fiche liée.',
          );
        }
      }
    }
    final s = data.settings;
    if (!s.eurRate.isFinite ||
        !s.usdRate.isFinite ||
        s.eurRate <= 0 ||
        s.usdRate <= 0 ||
        s.eurRate > 100000 ||
        s.usdRate > 100000) {
      throw const FormatException('Taux de change invalide.');
    }
    if (s.titheRules.any((r) => r.basisPoints < 0 || r.basisPoints > 10000) ||
        s.reminderDay < 1 ||
        s.reminderDay > 31 ||
        s.reminderHour < 0 ||
        s.reminderHour > 23 ||
        s.leadDays < 0 ||
        s.leadDays > 30 ||
        s.alertPercent < 1 ||
        s.alertPercent > 100 ||
        s.openingDonationDue < 0) {
      throw const FormatException(
        'Paramètres financiers ou de rappels invalides.',
      );
    }
    if (s.needsPercent +
                s.wantsPercent +
                s.savingsPercent +
                s.donationsPercent !=
            100 ||
        [
          s.needsPercent,
          s.wantsPercent,
          s.savingsPercent,
          s.donationsPercent,
        ].any((n) => n < 0)) {
      throw const FormatException(
        'La répartition budgétaire doit totaliser 100 %.',
      );
    }
    if (data.reviews.any((r) => r.rating < 0 || r.rating > 10)) {
      throw const FormatException('La note doit être comprise entre 0 et 10.');
    }
  }
}

/// Raccourcis pour les écrans qui affichent des montants internes.
String moneyBase(FinanceData data, num amount) =>
    const FinanceService().moneyBase(data, amount);

int baseToDisplay(FinanceData data, int amount) =>
    const FinanceService().baseToDisplay(data, amount);

int displayToBase(FinanceData data, int amount) =>
    const FinanceService().displayToBase(data, amount);
