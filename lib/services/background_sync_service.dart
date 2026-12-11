import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import 'finance_service.dart';
import 'profile_service.dart';
import 'secure_session_service.dart';

const _taskName = 'prinvestaPlanningSync';
const _uniqueTask = 'prinvesta-planning-sync';

@pragma('vm:entry-point')
void backgroundSyncDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    if (!Platform.isAndroid) return true;
    try {
      final profileService = ProfileService();
      final secure = SecureSessionService();
      final stored = await secure.read();
      if (stored == null) return true;
      final profiles = await profileService.list();
      final profile = profiles
          .where((p) => p.id == stored.profileId)
          .firstOrNull;
      if (profile == null) return true;
      final repository = await profileService.openWithKey(profile, stored.key);
      try {
        final data = await repository.load();
        if (!data.settings.backgroundSyncEnabled) return true;
        final result = const FinanceService().autoPostDuePlans(
          data,
          DateTime.now(),
        );
        if (result.changed) await repository.save(result.data);
      } finally {
        await repository.close();
      }
    } catch (_) {
      // Le worker ne doit jamais faire échouer le système de tâches.
    }
    return true;
  });
}

Future<void> initializeBackgroundSync() async {
  if (!Platform.isAndroid) return;
  try {
    await Workmanager().initialize(backgroundSyncDispatcher);
    await Workmanager().registerPeriodicTask(
      _uniqueTask,
      _taskName,
      frequency: const Duration(hours: 6),
      initialDelay: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.notRequired),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  } catch (_) {
    // Android peut refuser la tâche selon la version ou la batterie.
  }
}

Future<void> configureBackgroundSync(bool enabled) async {
  if (!Platform.isAndroid) return;
  try {
    if (enabled) {
      await Workmanager().registerPeriodicTask(
        _uniqueTask,
        _taskName,
        frequency: const Duration(hours: 6),
        initialDelay: const Duration(minutes: 15),
        constraints: Constraints(networkType: NetworkType.notRequired),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      );
    } else {
      await Workmanager().cancelByUniqueName(_uniqueTask);
    }
  } catch (_) {}
}
