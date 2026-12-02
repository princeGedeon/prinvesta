import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/reminder_model.dart';
import '../models/settings_model.dart';
import '../services/notification_service.dart';
import '../services/reminder_service.dart';
import 'finance_controller.dart';

final notificationServiceProvider = Provider((ref) => NotificationService());
final remindersProvider = Provider<List<ReminderModel>>((ref) {
  final data = ref.watch(financeControllerProvider).value;
  return data == null
      ? []
      : const ReminderService().build(data, DateTime.now());
});
final reminderControllerProvider = Provider((ref) => ReminderController(ref));

class ReminderController {
  ReminderController(this.ref);
  final Ref ref;
  Future<void> snooze(ReminderModel reminder) async {
    await ref.read(financeControllerProvider.notifier).mutate((data) {
      final json = data.settings.toJson();
      json['snoozedUntil'] = {
        ...data.settings.snoozedUntil,
        reminder.id: DateTime.now()
            .add(const Duration(days: 1))
            .toIso8601String(),
      };
      return data.copyWith(settings: SettingsModel.fromJson(json));
    });
  }
}
