import 'package:material_ui/material_ui.dart';

enum NavigationLayout {
  topBar('Barre du haut'),
  compactSidebar('Sidebar compacte'),
  collapsibleSidebar('Sidebar repliable');

  const NavigationLayout(this.label);
  final String label;
}

enum AppThemePreset {
  classic('Pro', 'Ardoise douce, cuivre et papier pierre.'),
  afro('Afro · Indigo', 'Indigo profond, or et lin naturel.'),
  afroTerre('Afro · Terre', 'Terre cuite, argile et vert sauge.'),
  afroForet('Afro · Forêt', 'Vert profond, or doux et sauge.'),
  afroSavane('Afro · Savane', 'Ocre, bordeaux et sable mat.'),
  afroOcean('Afro · Océan', 'Bleu pétrole, corail et brume bleutée.'),
  tech('Tech', 'Graphite, cyan et violet, dense et précis.'),
  deo('Déo', 'Bordeaux, laiton et crème, chaleureux et posé.'),
  custom('Personnalisé', 'Votre primaire, votre accent, votre fond.');

  const AppThemePreset(this.label, this.description);
  final String label;
  final String description;
}

/// Palettes mises en avant dans le sélecteur : quatre univers travaillés
/// clair/sombre, plus la palette personnalisée. Les anciennes palettes restent
/// lisibles et appliquées aux préférences déjà enregistrées.
const curatedThemePresets = <AppThemePreset>[
  AppThemePreset.classic,
  AppThemePreset.afro,
  AppThemePreset.afroTerre,
  AppThemePreset.afroForet,
  AppThemePreset.custom,
];

enum AppMotif {
  none('Sans motif'),
  woven('Tissage'),
  botanical('Végétal'),
  geometric('Géométrique'),
  hearts('Cœurs'),
  squares('Carrés'),
  rectangles('Rectangles');

  const AppMotif(this.label);
  final String label;
}

enum AppBackgroundPreset {
  linen('Lin', 0xFFE8E3D7),
  sage('Sauge', 0xFFDAE4D8),
  mist('Brume', 0xFFD9E5E7),
  rose('Rose doux', 0xFFFBF5F1),
  cloud('Nuage', 0xFFF3F6FA);

  const AppBackgroundPreset(this.label, this.colorValue);
  final String label;
  final int colorValue;

  static int safeColor(int value) =>
      values.any((p) => p.colorValue == value) ? value : linen.colorValue;
}

enum InterfaceScale {
  automatic('Automatique'),
  standard('Standard'),
  large('Grand'),
  television('Grand écran / TV');

  const InterfaceScale(this.label);
  final String label;
}

class AppPreferences {
  const AppPreferences({
    this.themeMode = ThemeMode.system,
    this.navigationLayout = NavigationLayout.collapsibleSidebar,
    this.simpleMode = true,
    this.themePreset = AppThemePreset.classic,
    this.customPrimary = 0xFF3159CE,
    this.customAccent = 0xFF24745E,
    this.customBackground = 0xFFF3F6FA,
    this.motif = AppMotif.none,
    this.motifIntensity = .35,
    this.interfaceScale = InterfaceScale.automatic,
    this.onboardingSeen = false,
  });

  final ThemeMode themeMode;
  final NavigationLayout navigationLayout;
  final bool simpleMode;
  final AppThemePreset themePreset;
  final int customPrimary;
  final int customAccent;
  final int customBackground;
  final AppMotif motif;
  final double motifIntensity;
  final InterfaceScale interfaceScale;
  final bool onboardingSeen;

  Color get customPrimaryColor => Color(customPrimary);
  Color get customAccentColor => Color(customAccent);
  Color get customBackgroundColor =>
      Color(AppBackgroundPreset.safeColor(customBackground));

  AppPreferences copyWith({
    ThemeMode? themeMode,
    NavigationLayout? navigationLayout,
    bool? simpleMode,
    AppThemePreset? themePreset,
    int? customPrimary,
    int? customAccent,
    int? customBackground,
    AppMotif? motif,
    double? motifIntensity,
    InterfaceScale? interfaceScale,
    bool? onboardingSeen,
  }) => AppPreferences(
    themeMode: themeMode ?? this.themeMode,
    navigationLayout: navigationLayout ?? this.navigationLayout,
    simpleMode: simpleMode ?? this.simpleMode,
    themePreset: themePreset ?? this.themePreset,
    customPrimary: customPrimary ?? this.customPrimary,
    customAccent: customAccent ?? this.customAccent,
    customBackground: AppBackgroundPreset.safeColor(
      customBackground ?? this.customBackground,
    ),
    motif: motif ?? this.motif,
    motifIntensity: (motifIntensity ?? this.motifIntensity).clamp(0, 1),
    interfaceScale: interfaceScale ?? this.interfaceScale,
    onboardingSeen: onboardingSeen ?? this.onboardingSeen,
  );

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode.name,
    'navigationLayout': navigationLayout.name,
    'simpleMode': simpleMode,
    'themePreset': themePreset.name,
    'customPrimary': customPrimary,
    'customAccent': customAccent,
    'customBackground': customBackground,
    'motif': motif.name,
    'motifIntensity': motifIntensity,
    'interfaceScale': interfaceScale.name,
    'onboardingSeen': onboardingSeen,
  };

  factory AppPreferences.fromJson(Map<String, dynamic> j) => AppPreferences(
    themeMode: ThemeMode.values.byName(j['themeMode'] ?? ThemeMode.system.name),
    navigationLayout: NavigationLayout.values.byName(
      j['navigationLayout'] ?? NavigationLayout.collapsibleSidebar.name,
    ),
    simpleMode: j['simpleMode'] ?? true,
    themePreset: AppThemePreset.values.byName(
      j['themePreset'] ?? AppThemePreset.classic.name,
    ),
    customPrimary: (j['customPrimary'] as num?)?.toInt() ?? 0xFF3159CE,
    customAccent: (j['customAccent'] as num?)?.toInt() ?? 0xFF24745E,
    customBackground: AppBackgroundPreset.safeColor(
      (j['customBackground'] as num?)?.toInt() ?? 0xFFF3F6FA,
    ),
    motif: AppMotif.values.firstWhere(
      (motif) => motif.name == j['motif'],
      orElse: () => AppMotif.none,
    ),
    motifIntensity: ((j['motifIntensity'] as num?)?.toDouble() ?? .35).clamp(
      0,
      1,
    ),
    interfaceScale: InterfaceScale.values.firstWhere(
      (value) => value.name == j['interfaceScale'],
      orElse: () => InterfaceScale.automatic,
    ),
    onboardingSeen: (j['onboardingSeen'] as bool?) ?? false,
  );
}
