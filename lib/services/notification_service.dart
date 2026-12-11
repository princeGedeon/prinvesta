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

  NotificationDetails _details({
    required bool sound,
    required bool vibration,
  }) => NotificationDetails(
    android: AndroidNotificationDetails(
      'prinvesta_private_reminders',
      'Rappels financiers',
      channelDescription: 'Rappels sans montant ni nom de bénéficiaire',
      visibility: NotificationVisibility.private,
      importance: sound ? Importance.high : Importance.defaultImportance,
      playSound: sound,
      enableVibration: vibration,
    ),
    macOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: sound,
    ),
    linux: const LinuxNotificationDetails(),
  );

  Future<void> initialize() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
          defaultPresentAlert: true,
          defaultPresentBadge: true,
          defaultPresentSound: true,
        ),
        linux: LinuxInitializationSettings(defaultActionName: 'Ouvrir'),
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
    if (!Platform.isAndroid && !Platform.isMacOS) return true;
    if (Platform.isMacOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          false;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission() ??
        false;
  }

  Future<String?> synchronize(FinanceData data) async {
    await initialize();
    if (Platform.isWindows || Platform.isLinux) {
      // Windows et Linux affichent les échéances dans l'application et le
      // centre de rappels ; Android et macOS reçoivent la programmation.
      return null;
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
    final details = _details(
      sound: data.settings.notificationSound,
      vibration: data.settings.notificationVibration,
    );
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
    final months = [
      for (var i = 0; i < 4; i++) DateTime(now.year, now.month + i),
    ];
    var planned = 0;
    for (final plan in data.plannedOperations) {
      if (!plan.active || planned >= 60) continue;
      for (final month in months) {
        if (planned >= 60) break;
        final date = plan.occurrenceIn(month);
        if (date == null) continue;
        final when = DateTime(
          date.year,
          date.month,
          date.day,
          data.settings.reminderHour,
        );
        if (!when.isAfter(now)) continue;
        final key = plan.occurrenceKey(date);
        await _plugin.zonedSchedule(
          id: _stableId('plan:${plan.id}:$key'),
          title: 'Prinvesta · Planification',
          body: plan.actionMode == PlanActionMode.automatic
              ? 'Une échéance prévue aujourd’hui. Elle sera comptabilisée à l’ouverture de l’application.'
              : 'Une échéance planifiée vous attend. Ouvrez Prinvesta pour la vérifier.',
          scheduledDate: tz.TZDateTime.from(when, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: '/planning',
        );
        planned++;
      }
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

  Future<void> test({bool sound = true, bool vibration = true}) async {
    await initialize();
    await _plugin.show(
      id: 2147483646,
      title: 'Prinvesta',
      body: 'Vos rappels privés sont prêts.',
      notificationDetails: _details(sound: sound, vibration: vibration),
      payload: '/reminders',
    );
  }

  Future<void> clear() async {
    if (_initialized && !Platform.isWindows) await _plugin.cancelAll();
  }
}
