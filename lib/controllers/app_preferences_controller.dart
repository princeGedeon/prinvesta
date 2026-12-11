import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_preferences.dart';
import '../services/app_preferences_service.dart';

final appPreferencesServiceProvider = Provider(
  (ref) => AppPreferencesService(),
);
final appPreferencesProvider =
    AsyncNotifierProvider<AppPreferencesController, AppPreferences>(
      AppPreferencesController.new,
    );

class AppPreferencesController extends AsyncNotifier<AppPreferences> {
  @override
  Future<AppPreferences> build() =>
      ref.read(appPreferencesServiceProvider).load();

  Future<void> setThemeMode(ThemeMode mode) =>
      _update((value) => value.copyWith(themeMode: mode));

  Future<void> setNavigationLayout(NavigationLayout layout) =>
      _update((value) => value.copyWith(navigationLayout: layout));

  Future<void> setSimpleMode(bool simple) =>
      _update((value) => value.copyWith(simpleMode: simple));

  Future<void> _update(AppPreferences Function(AppPreferences) update) async {
    final current = state.value ?? const AppPreferences();
    final next = update(current);
    state = AsyncData(next);
    await ref.read(appPreferencesServiceProvider).save(next);
  }
}
