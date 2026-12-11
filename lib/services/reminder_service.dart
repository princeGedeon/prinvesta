import 'dart:math' as math;

import '../core/formatters.dart';
import '../models/finance_data.dart';
import '../models/reminder_model.dart';
import 'finance_service.dart';

class ReminderService {
  const ReminderService();
  List<ReminderModel> build(FinanceData data, DateTime now) {
    const finance = FinanceService();
    final month = monthOf(now), result = <ReminderModel>[];
    final summary = finance.summarize(data, month);
    final settings = data.settings;
    if (summary.donationDue > 0) {
      final categories = data.categories.where(
        (c) => c.type == OperationType.donation,
      );
      result.add(
        ReminderModel(
          id: 'donations-${month.toIso8601String()}',
          title: 'Dîme et dons à verser',
          detail: 'Un montant est réservé. Confirmez uniquement les versements réellement effectués.',
          dueDate: DateTime(
            now.year,
            now.month,
            math.min(
              settings.reminderDay,
              DateTime(now.year, now.month + 1, 0).day,
            ),
          ),
          route: '/donations',
          amount: summary.donationDue,
          categoryId: categories.isEmpty ? null : categories.first.id,
        ),
      );
    }
    for (final c in data.commitments.where((e) => e.active)) {
      if (c.type == CommitmentType.loan || c.type == CommitmentType.debt) {
        final balance = finance.outstanding(data, c, now);
        if (balance > 0 && c.dueDate != null) {
          result.add(
            ReminderModel(
              id: 'deadline-${c.id}',
              title: c.name,
              detail: c.type == CommitmentType.loan
                  ? 'Remboursement à recevoir'
                  : 'Fin de remboursement prévue',
              dueDate: c.dueDate!,
              route: '/commitments/${c.type.name}',
              amount: balance,
              commitmentId: c.id,
            ),
          );
        }
      }
      if (c.type == CommitmentType.loan) continue;
      for (var offset = 0; offset < 2; offset++) {
        final m = DateTime(month.year, month.month + offset);
        var paid = finance.paidThisMonth(data, c, m);
        final plan = finance.planned(data, c, m);
        var allocated = 0;
        for (final due in finance.occurrences(c, m)) {
          final installment = math.min(c.amount, math.max(0, plan - allocated));
          allocated += installment;
          final rest = math.max(0, installment - paid);
          paid = math.max(0, paid - installment);
          if (rest <= 0) continue;
          result.add(
            ReminderModel(
              id: 'due-${c.id}-${due.toIso8601String()}',
              title: c.name,
              detail: c.type.label,
              dueDate: due,
              route: '/commitments/${c.type.name}',
              amount: rest,
              commitmentId: c.id,
              categoryId: c.categoryId,
            ),
          );
        }
      }
    }
    for (final c in data.categories.where((e) => e.type.consumption)) {
      final b = finance.budget(data, c.id, month),
          s = finance.spent(data, c.id, month);
      if (s > 0 && b > 0 && s * 100 >= b * settings.alertPercent) {
        result.add(
          ReminderModel(
            id: 'budget-${c.id}-${month.toIso8601String()}',
            title: c.name,
            detail: s > b ? 'Enveloppe dépassée' : 'Enveloppe presque épuisée',
            dueDate: month,
            route: '/budgets',
            amount: math.max(0, b - s),
          ),
        );
      }
    }
    if (settings.dailyReminder) {
      for (var d = 0; d < 14; d++) {
        final day = DateTime(now.year, now.month, now.day + d);
        result.add(
          ReminderModel(
            id: 'daily-${day.toIso8601String()}',
            title: 'Faire le point sur le journal',
            detail: 'Notez les opérations de la journée.',
            dueDate: day,
            route: '/transactions',
          ),
        );
      }
    }
    result.add(
      ReminderModel(
        id: 'review-${month.toIso8601String()}',
        title: 'Préparer le bilan mensuel',
        detail: 'Vérifiez vos engagements et notez vos mesures pour le mois suivant.',
        dueDate: DateTime(now.year, now.month + 1, 0),
        route: '/review',
      ),
    );
    result.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return result;
  }

  DateTime deliveryTime(
    ReminderModel reminder,
    SettingsModel settings,
    DateTime now,
  ) {
    final snoozed = settings.snoozedUntil[reminder.id];
    if (snoozed != null && DateTime.parse(snoozed).isAfter(now)) {
      return DateTime.parse(snoozed);
    }
    final before = reminder.dueDate.subtract(
      Duration(days: reminder.id.startsWith('daily-') ? 0 : settings.leadDays),
    );
    var time = DateTime(
      before.year,
      before.month,
      before.day,
      settings.reminderHour,
    );
    if (!time.isAfter(now)) {
      time = DateTime(now.year, now.month, now.day, settings.reminderHour);
      if (!time.isAfter(now)) {
        time = DateTime(
          now.year,
          now.month,
          now.day + 1,
          settings.reminderHour,
        );
      }
    }
    return time;
  }
}
