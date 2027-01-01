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
  Future<void> _pendingSave = Future.value();
  @override
  Future<AppPreferences> build() =>
      ref.read(appPreferencesServiceProvider).load();

  Future<void> setThemeMode(ThemeMode mode) =>
      _update((value) => value.copyWith(themeMode: mode));

  Future<void> setNavigationLayout(NavigationLayout layout) =>
      _update((value) => value.copyWith(navigationLayout: layout));

  Future<void> setSimpleMode(bool simple) =>
      _update((value) => value.copyWith(simpleMode: simple));

  Future<void> setThemePreset(AppThemePreset preset) =>
      _update((value) => value.copyWith(themePreset: preset));

  Future<void> setInterfaceScale(InterfaceScale scale) =>
      _update((value) => value.copyWith(interfaceScale: scale));

  Future<void> setMotif(AppMotif motif) =>
      _update((value) => value.copyWith(motif: motif));

  Future<void> setMotifIntensity(double intensity) =>
      _update((value) => value.copyWith(motifIntensity: intensity));

  Future<void> completeOnboarding() =>
      _update((value) => value.copyWith(onboardingSeen: true));

  Future<void> resetAppearance() =>
      _update((value) => AppPreferences(onboardingSeen: value.onboardingSeen));

  Future<void> setCustomPalette({int? primary, int? accent, int? background}) =>
      _update(
        (value) => value.copyWith(
          themePreset: AppThemePreset.custom,
          customPrimary: primary,
          customAccent: accent,
          customBackground: background == null
              ? null
              : AppBackgroundPreset.safeColor(background),
        ),
      );

  Future<void> _update(AppPreferences Function(AppPreferences) update) async {
    final current = state.value ?? const AppPreferences();
    final next = update(current);
    state = AsyncData(next);
    final service = ref.read(appPreferencesServiceProvider);
    final save = _pendingSave.then((_) => service.save(next));
    _pendingSave = save.catchError((Object _) {});
    await save;
  }
}
