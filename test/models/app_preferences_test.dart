import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prinvesta/app/app_theme.dart';
import 'package:prinvesta/models/app_preferences.dart';

void main() {
  test('les fonds libres sont ramenés à une palette sûre', () {
    final preferences = AppPreferences.fromJson({
      'customBackground': 0xFFFF00FF,
    });
    expect(preferences.customBackground, AppBackgroundPreset.linen.colorValue);
    for (final background in AppBackgroundPreset.values) {
      expect(
        AppBackgroundPreset.safeColor(background.colorValue),
        background.colorValue,
      );
      for (final seed in [0xFFFFFFFF, 0xFF000000, 0xFFFFFF00, 0xFF00FF00]) {
        for (final brightness in Brightness.values) {
          final theme = buildTheme(
            preset: AppThemePreset.custom,
            brightness: brightness,
            customBackground: background.colorValue,
            customPrimary: seed,
          );
          final foreground = theme.colorScheme.primary.computeLuminance();
          final surface = theme.colorScheme.surface.computeLuminance();
          final contrast = foreground > surface
              ? (foreground + .05) / (surface + .05)
              : (surface + .05) / (foreground + .05);
          expect(contrast, greaterThanOrEqualTo(4.5));
          expect(theme.badgeTheme.backgroundColor, theme.colorScheme.secondary);
        }
      }
    }
  });
  test('cinq palettes afro distinctes et un défaut sans blanc pur', () {
    final afro = AppThemePreset.values.where(
      (preset) => preset.name.startsWith('afro'),
    );
    expect(afro.length, 5);
    expect(const AppPreferences().themePreset, AppThemePreset.classic);
    expect(
      afro
          .map((preset) => buildTheme(preset: preset).colorScheme.primary)
          .toSet()
          .length,
      5,
    );
    for (final preset in afro) {
      for (final brightness in Brightness.values) {
        final theme = buildTheme(preset: preset, brightness: brightness);
        final palette = theme.extension<AppPalette>()!;
        expect(palette.surface, isNot(Colors.white));
        final foreground = palette.ink.computeLuminance();
        final background = palette.surface.computeLuminance();
        final contrast = foreground > background
            ? (foreground + .05) / (background + .05)
            : (background + .05) / (foreground + .05);
        expect(
          contrast,
          greaterThanOrEqualTo(4.5),
          reason: '${preset.name} ${brightness.name}',
        );
      }
    }
  });
  test(
    'les préférences conservent la palette et les couleurs personnalisées',
    () {
      const preferences = AppPreferences(
        themeMode: ThemeMode.dark,
        navigationLayout: NavigationLayout.compactSidebar,
        simpleMode: false,
        themePreset: AppThemePreset.custom,
        customPrimary: 0xFF8A3B4A,
        customAccent: 0xFFB5854A,
        customBackground: 0xFFFBF5F1,
        motif: AppMotif.botanical,
        motifIntensity: .6,
      );

      final restored = AppPreferences.fromJson(preferences.toJson());

      expect(restored.themeMode, ThemeMode.dark);
      expect(restored.navigationLayout, NavigationLayout.compactSidebar);
      expect(restored.simpleMode, isFalse);
      expect(restored.themePreset, AppThemePreset.custom);
      expect(restored.customPrimary, 0xFF8A3B4A);
      expect(restored.customAccent, 0xFFB5854A);
      expect(restored.customBackground, 0xFFFBF5F1);
      expect(restored.motif, AppMotif.botanical);
      expect(restored.motifIntensity, .6);
    },
  );

  test(
    'les anciennes préférences restent lisibles avec les valeurs par défaut',
    () {
      final restored = AppPreferences.fromJson({
        'themeMode': 'system',
        'navigationLayout': 'collapsibleSidebar',
        'simpleMode': true,
      });

      expect(restored.themePreset, AppThemePreset.classic);
      expect(restored.customPrimaryColor, const Color(0xFF3159CE));
    },
  );

  test('chaque palette expose sa couleur principale au thème', () {
    expect(
      buildTheme(preset: AppThemePreset.afro).colorScheme.primary,
      const Color(0xFF1D3557),
    );
    expect(
      buildTheme(preset: AppThemePreset.tech).colorScheme.primary,
      const Color(0xFF0E7490),
    );
    expect(
      buildTheme(preset: AppThemePreset.deo).colorScheme.primary,
      const Color(0xFF8A3B4A),
    );
    expect(
      buildTheme(
        preset: AppThemePreset.custom,
        customPrimary: 0xFF7C3AED,
        customAccent: 0xFF0F766E,
        customBackground: 0xFFF8FAFC,
      ).colorScheme.primary,
      const Color(0xFF7C3AED),
    );
  });

  test('les anciennes préférences et intensités hors limites sont sûres', () {
    final prefs = AppPreferences.fromJson({
      'motif': 'inconnu',
      'motifIntensity': 4,
    });
    expect(prefs.motif, AppMotif.none);
    expect(prefs.motifIntensity, 1);
    expect(prefs.copyWith(motifIntensity: -1).motifIntensity, 0);
  });

  test('la palette sombre personnalisée garde un contraste lisible', () {
    final theme = buildTheme(
      brightness: Brightness.dark,
      preset: AppThemePreset.custom,
      customPrimary: 0xFF111111,
      customAccent: 0xFF222222,
      customBackground: 0xFF101010,
    );
    final palette = theme.extension<AppPalette>();

    expect(palette, isNotNull);
    expect(palette!.ink.computeLuminance(), greaterThan(.5));
    expect(theme.colorScheme.primary.computeLuminance(), greaterThan(.08));
  });

  test('le thème clair Pro est chaleureux et laisse le guide se souvenir', () {
    expect(curatedThemePresets, hasLength(5));
    final light = buildTheme(
      brightness: Brightness.light,
      preset: AppThemePreset.classic,
    ).extension<AppPalette>()!;
    expect(light.surface, isNot(Colors.white));
    expect(light.background, isNot(AppColors.background));
    expect(light.ink.computeLuminance(), lessThan(.1));

    const preferences = AppPreferences(onboardingSeen: true);
    final restored = AppPreferences.fromJson(preferences.toJson());
    expect(restored.onboardingSeen, isTrue);
    expect(AppPreferences.fromJson(const {}).onboardingSeen, isFalse);
  });
}
