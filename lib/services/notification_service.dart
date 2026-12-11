import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/finance_data.dart';
import 'reminder_service.dart';

class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  void Function(String route)? onOpen;
  static const details = NotificationDetails(
    android: AndroidNotificationDetails(
      'prinvesta_private_reminders',
      'Rappels financiers',
      channelDescription: 'Rappels sans montant ni nom de bénéficiaire',
      visibility: NotificationVisibility.private,
      importance: Importance.defaultImportance,
    ),
  );

  Future<void> initialize() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        windows: WindowsInitializationSettings(
          appName: 'Prinvesta',
          appUserModelId: 'Prinvesta.Finance.Desktop',
          guid: '2d9d443e-95a7-4e8a-b50d-157dc16515b3',
        ),
      ),
      onDidReceiveNotificationResponse: (response) =>
          onOpen?.call(response.payload ?? '/reminders'),
    );
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    await initialize();
    if (!Platform.isAndroid) return true;
    return await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission() ??
        false;
  }

  Future<String?> synchronize(FinanceData data) async {
    await initialize();
    if (Platform.isWindows) {
      // Sans identité MSIX, l'annulation des toasts n'est pas fiable.
      // Ne pas programmer des rappels qui survivraient à un changement de profil.
      return data.settings.notificationsEnabled
          ? 'Windows : consultez le centre de rappels. La programmation système nécessite un packaging MSIX, non activé dans cette version.'
          : null;
    }
    await _plugin.cancelAll();
    if (!data.settings.notificationsEnabled) return null;
    final enabled = await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.areNotificationsEnabled();
    if (enabled == false) {
      return 'Les notifications sont refusées par Android. Les rappels restent accessibles dans l’application.';
    }
    final now = DateTime.now();
    final reminders = const ReminderService().build(data, now);
    for (final reminder in reminders.take(60)) {
      final when = const ReminderService().deliveryTime(
        reminder,
        data.settings,
        now,
      );
      await _plugin.zonedSchedule(
        id: _stableId(reminder.id),
        title: 'Prinvesta',
        body: 'Un engagement financier vous attend. Ouvrez votre espace privé.',
        scheduledDate: tz.TZDateTime.from(when, tz.local),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: reminder.route,
      );
    }
    return null;
  }

  int _stableId(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  Future<void> test() async {
    await initialize();
    await _plugin.show(
      id: 2147483646,
      title: 'Prinvesta',
      body: 'Vos rappels privés sont prêts.',
      notificationDetails: details,
      payload: '/reminders',
    );
  }

  Future<void> clear() async {
    if (_initialized && !Platform.isWindows) await _plugin.cancelAll();
  }
}
