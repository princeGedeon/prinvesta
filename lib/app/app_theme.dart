import 'package:material_ui/material_ui.dart';

import '../models/app_preferences.dart';

abstract final class AppColors {
  static const ink = Color(0xFF203855),
      blue = Color(0xFF3159CE),
      background = Color(0xFFF3F6FA);
  static const green = Color(0xFF24745E),
      amber = Color(0xFFAE7416),
      danger = Color(0xFFB63F48),
      muted = Color(0xFF64748B);
}

/// Couleurs sémantiques exposées à toute l'application via le thème.
///
/// Les écrans qui doivent suivre une palette personnalisée utilisent
/// `context.appColors` au lieu des constantes historiques [AppColors].
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.primary,
    required this.secondary,
    required this.background,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.line,
    required this.fill,
    required this.positive,
    required this.warning,
    required this.danger,
  });

  final Color primary;
  final Color secondary;
  final Color background;
  final Color surface;
  final Color ink;
  final Color muted;
  final Color line;
  final Color fill;
  final Color positive;
  final Color warning;
  final Color danger;

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ??
      AppPalette.fromColors(
        brightness: Theme.of(context).brightness,
        primary: AppColors.blue,
        secondary: AppColors.green,
        background: AppColors.background,
      );

  factory AppPalette.fromColors({
    required Brightness brightness,
    required Color primary,
    required Color secondary,
    required Color background,
  }) {
    final dark = brightness == Brightness.dark;
    final base = dark ? _mix(background, Colors.black, .84) : background;
    final surface = dark || background.computeLuminance() <= .5
        ? _mix(base, Colors.white, .06)
        : _mix(background, Colors.white, .55);
    final ink = dark
        ? _mix(background, Colors.white, .88)
        : background.computeLuminance() > .5
        ? _mix(background, Colors.black, .86)
        : _mix(background, Colors.white, .88);
    return AppPalette(
      primary: _readableAccent(primary, surface),
      secondary: _readableAccent(secondary, surface),
      background: base,
      surface: surface,
      ink: ink,
      muted: _mix(ink, base, .48),
      line: _mix(base, ink, dark ? .24 : .16),
      fill: _mix(base, surface, .55),
      positive: dark ? const Color(0xFF8FD3AE) : const Color(0xFF24745E),
      warning: dark ? const Color(0xFFF0C36D) : const Color(0xFFAE7416),
      danger: dark ? const Color(0xFFF08A96) : const Color(0xFFB63F48),
    );
  }

  @override
  AppPalette copyWith({
    Color? primary,
    Color? secondary,
    Color? background,
    Color? surface,
    Color? ink,
    Color? muted,
    Color? line,
    Color? fill,
    Color? positive,
    Color? warning,
    Color? danger,
  }) => AppPalette(
    primary: primary ?? this.primary,
    secondary: secondary ?? this.secondary,
    background: background ?? this.background,
    surface: surface ?? this.surface,
    ink: ink ?? this.ink,
    muted: muted ?? this.muted,
    line: line ?? this.line,
    fill: fill ?? this.fill,
    positive: positive ?? this.positive,
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
  );

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      primary: Color.lerp(primary, other.primary, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      fill: Color.lerp(fill, other.fill, t)!,
      positive: Color.lerp(positive, other.positive, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get appColors => AppPalette.of(this);
}

@immutable
class AppDecoration extends ThemeExtension<AppDecoration> {
  const AppDecoration({this.motif = AppMotif.woven, this.intensity = .35});

  final AppMotif motif;
  final double intensity;

  @override
  AppDecoration copyWith({AppMotif? motif, double? intensity}) => AppDecoration(
    motif: motif ?? this.motif,
    intensity: intensity ?? this.intensity,
  );

  @override
  AppDecoration lerp(covariant AppDecoration? other, double t) => other == null
      ? this
      : AppDecoration(
          motif: t < .5 ? motif : other.motif,
          intensity: intensity + (other.intensity - intensity) * t,
        );
}

ThemeData buildTheme({
  Brightness brightness = Brightness.light,
  AppThemePreset preset = AppThemePreset.classic,
  int customPrimary = 0xFF3159CE,
  int customAccent = 0xFF24745E,
  int customBackground = 0xFFF3F6FA,
  AppMotif motif = AppMotif.woven,
  double motifIntensity = .35,
}) {
  final palette = _palette(
    brightness: brightness,
    preset: preset,
    customPrimary: Color(customPrimary),
    customAccent: Color(customAccent),
    customBackground: Color(AppBackgroundPreset.safeColor(customBackground)),
  );
  final dark = brightness == Brightness.dark;
  final onPrimary = _foreground(palette.primary);
  final onSecondary = _foreground(palette.secondary);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: palette.primary,
        brightness: brightness,
        surface: palette.surface,
      ).copyWith(
        primary: palette.primary,
        onPrimary: onPrimary,
        primaryContainer: _mix(palette.surface, palette.primary, .08),
        onPrimaryContainer: palette.ink,
        secondary: palette.secondary,
        onSecondary: onSecondary,
        secondaryContainer: _mix(palette.surface, palette.secondary, .08),
        onSecondaryContainer: palette.ink,
        tertiary: palette.positive,
        onTertiary: _foreground(palette.positive),
        tertiaryContainer: _mix(palette.surface, palette.warning, .08),
        onTertiaryContainer: palette.ink,
        error: palette.danger,
        onError: _foreground(palette.danger),
        surface: palette.surface,
        onSurface: palette.ink,
        onSurfaceVariant: palette.muted,
        outline: palette.line,
        surfaceContainerLowest: palette.background,
        surfaceContainerLow: palette.fill,
        surfaceContainer: palette.surface,
        surfaceContainerHigh: palette.fill,
        surfaceContainerHighest: palette.fill,
      );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.background,
    fontFamily: 'Segoe UI',
    visualDensity: VisualDensity.standard,
    extensions: [
      palette,
      AppDecoration(motif: motif, intensity: motifIntensity),
    ],
    textTheme: TextTheme(
      headlineLarge: TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.2,
        color: palette.ink,
      ),
      headlineMedium: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -.6,
        color: palette.ink,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: palette.ink,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: palette.ink,
      ),
      bodyMedium: TextStyle(fontSize: 14, color: palette.ink, height: 1.45),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: palette.surface,
      foregroundColor: palette.ink,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: palette.line),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: palette.fill,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: BorderSide(color: palette.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: BorderSide(color: palette.line),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: palette.primary,
        foregroundColor: onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.primary,
        side: BorderSide(color: palette.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: palette.primary),
    ),
    dividerTheme: DividerThemeData(color: palette.line, thickness: 1),
    dialogTheme: DialogThemeData(backgroundColor: palette.surface),
    popupMenuTheme: PopupMenuThemeData(color: palette.surface),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: palette.surface,
      indicatorColor: palette.primary.withValues(alpha: dark ? .24 : .14),
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 11, color: palette.muted),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? palette.primary
              : palette.muted,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: palette.surface,
      selectedIconTheme: IconThemeData(color: palette.primary),
      unselectedIconTheme: IconThemeData(color: palette.muted),
      selectedLabelTextStyle: TextStyle(
        color: palette.primary,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelTextStyle: TextStyle(color: palette.muted),
      indicatorColor: palette.primary.withValues(alpha: .14),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: palette.ink,
      contentTextStyle: TextStyle(color: _foreground(palette.ink)),
      behavior: SnackBarBehavior.floating,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: palette.primary),
    badgeTheme: BadgeThemeData(
      backgroundColor: palette.secondary,
      textColor: onSecondary,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: palette.primary,
      selectionColor: palette.primary.withValues(alpha: .2),
      selectionHandleColor: palette.primary,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? palette.primary
            : palette.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? palette.primary.withValues(alpha: .35)
            : palette.line,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: palette.fill,
      side: BorderSide(color: palette.line),
      selectedColor: palette.primary.withValues(alpha: .16),
      labelStyle: TextStyle(color: palette.ink),
    ),
  );
}

AppPalette _palette({
  required Brightness brightness,
  required AppThemePreset preset,
  required Color customPrimary,
  required Color customAccent,
  required Color customBackground,
}) {
  final dark = brightness == Brightness.dark;
  return switch (preset) {
    AppThemePreset.classic =>
      dark
          ? const AppPalette(
              primary: Color(0xFF93BCCF),
              secondary: Color(0xFFE0B47A),
              background: Color(0xFF15191D),
              surface: Color(0xFF1E242A),
              ink: Color(0xFFEFEBE4),
              muted: Color(0xFFA8AFB5),
              line: Color(0xFF343D45),
              fill: Color(0xFF1A2025),
              positive: Color(0xFF8FD3AE),
              warning: Color(0xFFF0C36D),
              danger: Color(0xFFF08A96),
            )
          : const AppPalette(
              primary: Color(0xFF2D4857),
              secondary: Color(0xFF96652B),
              background: Color(0xFFECE8DF),
              surface: Color(0xFFF7F4ED),
              ink: Color(0xFF20262C),
              muted: Color(0xFF5E666D),
              line: Color(0xFFDDD6C9),
              fill: Color(0xFFEFEAE0),
              positive: Color(0xFF1E6B55),
              warning: Color(0xFFA45F1B),
              danger: Color(0xFFB23A48),
            ),
    AppThemePreset.afro =>
      dark
          ? const AppPalette(
              primary: Color(0xFFE0B05C),
              secondary: Color(0xFF82C8A9),
              background: Color(0xFF11140F),
              surface: Color(0xFF181C16),
              ink: Color(0xFFF1ECDF),
              muted: Color(0xFFAAA392),
              line: Color(0xFF353A2F),
              fill: Color(0xFF1E231C),
              positive: Color(0xFF82C8A9),
              warning: Color(0xFFE0B05C),
              danger: Color(0xFFDF8A70),
            )
          : const AppPalette(
              primary: Color(0xFF1D3557),
              secondary: Color(0xFFB7822F),
              background: Color(0xFFE8E3D7),
              surface: Color(0xFFF0EBDF),
              ink: Color(0xFF171512),
              muted: Color(0xFF665F52),
              line: Color(0xFFD6CDBB),
              fill: Color(0xFFEAE4D6),
              positive: Color(0xFF144D3E),
              warning: Color(0xFFB7822F),
              danger: Color(0xFF933B2D),
            ),
    AppThemePreset.afroTerre => _afroVariant(
      brightness: brightness,
      primary: const Color(0xFF93482F),
      darkPrimary: const Color(0xFFE7A585),
      accent: const Color(0xFF306B63),
      darkAccent: const Color(0xFF8DC7B6),
      lightBackground: const Color(0xFFEADCD3),
      darkBackground: const Color(0xFF211713),
    ),
    AppThemePreset.afroForet => _afroVariant(
      brightness: brightness,
      primary: const Color(0xFF225C46),
      darkPrimary: const Color(0xFF96CDA8),
      accent: const Color(0xFF976B23),
      darkAccent: const Color(0xFFE1BD76),
      lightBackground: const Color(0xFFDAE4D8),
      darkBackground: const Color(0xFF111E18),
    ),
    AppThemePreset.afroSavane => _afroVariant(
      brightness: brightness,
      primary: const Color(0xFF825B16),
      darkPrimary: const Color(0xFFE7C477),
      accent: const Color(0xFF823B4A),
      darkAccent: const Color(0xFFE3A1AF),
      lightBackground: const Color(0xFFE8DFC6),
      darkBackground: const Color(0xFF211C11),
    ),
    AppThemePreset.afroOcean => _afroVariant(
      brightness: brightness,
      primary: const Color(0xFF205D70),
      darkPrimary: const Color(0xFF8DCAD9),
      accent: const Color(0xFFAA523F),
      darkAccent: const Color(0xFFEFAE94),
      lightBackground: const Color(0xFFD9E5E7),
      darkBackground: const Color(0xFF102027),
    ),
    AppThemePreset.tech =>
      dark
          ? const AppPalette(
              primary: Color(0xFF22D3EE),
              secondary: Color(0xFFA78BFA),
              background: Color(0xFF080C12),
              surface: Color(0xFF101722),
              ink: Color(0xFFE6EDF7),
              muted: Color(0xFF93A4BA),
              line: Color(0xFF223044),
              fill: Color(0xFF0C131D),
              positive: Color(0xFF4ADE80),
              warning: Color(0xFFFBBF24),
              danger: Color(0xFFFB7185),
            )
          : const AppPalette(
              primary: Color(0xFF0E7490),
              secondary: Color(0xFF6D28D9),
              background: Color(0xFFF4F7FB),
              surface: Colors.white,
              ink: Color(0xFF0F172A),
              muted: Color(0xFF526077),
              line: Color(0xFFD8E1EC),
              fill: Color(0xFFF7FAFD),
              positive: Color(0xFF15803D),
              warning: Color(0xFFB45309),
              danger: Color(0xFFBE123C),
            ),
    AppThemePreset.deo =>
      dark
          ? const AppPalette(
              primary: Color(0xFFE7A6B3),
              secondary: Color(0xFFD6B26A),
              background: Color(0xFF171012),
              surface: Color(0xFF22171A),
              ink: Color(0xFFF4E8E9),
              muted: Color(0xFFB9A3A6),
              line: Color(0xFF3A282D),
              fill: Color(0xFF2A1D21),
              positive: Color(0xFF8FD3AE),
              warning: Color(0xFFD6B26A),
              danger: Color(0xFFF08A96),
            )
          : const AppPalette(
              primary: Color(0xFF8A3B4A),
              secondary: Color(0xFFB5854A),
              background: Color(0xFFFBF5F1),
              surface: Color(0xFFFFFDFC),
              ink: Color(0xFF2A1A1D),
              muted: Color(0xFF756064),
              line: Color(0xFFE7D8D5),
              fill: Color(0xFFFBF1ED),
              positive: Color(0xFF3B7A57),
              warning: Color(0xFFB5854A),
              danger: Color(0xFFB23A48),
            ),
    AppThemePreset.custom => AppPalette.fromColors(
      brightness: brightness,
      primary: dark && customPrimary.computeLuminance() < .22
          ? _mix(customPrimary, Colors.white, .36)
          : customPrimary,
      secondary: dark && customAccent.computeLuminance() < .22
          ? _mix(customAccent, Colors.white, .30)
          : customAccent,
      background: customBackground,
    ),
  };
}

Color _foreground(Color color) =>
    color.computeLuminance() > .179 ? Colors.black : Colors.white;

Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

Color _readableAccent(Color color, Color surface) {
  final base = surface.computeLuminance();
  double contrast(Color value) {
    final luminance = value.computeLuminance();
    return luminance > base
        ? (luminance + .05) / (base + .05)
        : (base + .05) / (luminance + .05);
  }

  if (contrast(color) >= 4.5) return color;
  final target = base > .179 ? Colors.black : Colors.white;
  for (var step = 1; step <= 20; step++) {
    final adjusted = _mix(color, target, step / 20);
    if (contrast(adjusted) >= 4.5) return adjusted;
  }
  return target;
}

AppPalette _afroVariant({
  required Brightness brightness,
  required Color primary,
  required Color darkPrimary,
  required Color accent,
  required Color darkAccent,
  required Color lightBackground,
  required Color darkBackground,
}) {
  final dark = brightness == Brightness.dark;
  final background = dark ? darkBackground : lightBackground;
  return AppPalette.fromColors(
    brightness: brightness,
    primary: dark ? darkPrimary : primary,
    secondary: dark ? darkAccent : accent,
    background: background,
  ).copyWith(
    background: background,
    surface: _mix(background, Colors.white, dark ? .045 : .22),
    fill: _mix(background, Colors.white, dark ? .025 : .08),
    line: _mix(background, dark ? Colors.white : Colors.black, .15),
  );
}
