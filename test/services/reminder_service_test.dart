import 'package:flutter_test/flutter_test.dart';
import 'package:prinvesta/models/finance_data.dart';
import 'package:prinvesta/services/reminder_service.dart';

import '../helpers/fixtures.dart';

void main() {
  const service = ReminderService();
  test(
    'un rappel de dons ne crée aucune opération et disparaît après versement',
    () {
      var data = fixture();
      data = data.copyWith(
        transactions: [operation(data, 'salary', OperationType.income, 100000)],
      );
      final reminders = service.build(data, DateTime(2026, 1, 12));
      expect(
        reminders.where((r) => r.id.startsWith('donations-')).single.amount,
        10000,
      );
      expect(data.transactions.length, 1);
      data = data.copyWith(
        transactions: [
          ...data.transactions,
          operation(data, 'paid', OperationType.donation, 10000),
        ],
      );
      expect(
        service
            .build(data, DateTime(2026, 1, 12))
            .where((r) => r.id.startsWith('donations-')),
        isEmpty,
      );
    },
  );
  test('les identifiants sont stables et les reports respectés', () {
    final data = fixture();
    final reminder = service.build(data, DateTime(2026, 1, 12)).single;
    final other = service.build(data, DateTime(2026, 1, 13)).single;
    expect(reminder.id, other.id);
    final settings = SettingsModel.fromJson({
      ...data.settings.toJson(),
      'snoozedUntil': {reminder.id: DateTime(2026, 2, 2, 19).toIso8601String()},
    });
    expect(
      service.deliveryTime(reminder, settings, DateTime(2026, 1, 12)),
      DateTime(2026, 2, 2, 19),
    );
  });
}
