import 'package:material_ui/material_ui.dart';

enum NavigationLayout {
  topBar('Barre du haut'),
  compactSidebar('Sidebar compacte'),
  collapsibleSidebar('Sidebar repliable');

  const NavigationLayout(this.label);
  final String label;
}

enum AppThemePreset {
  classic('Classique', 'Bleu Prinvesta, net et familier.'),
  afro('Afro · Indigo', 'Indigo tissé, or et fond lin.'),
  afroTerre('Afro · Terre', 'Terre cuite, cuivre et argile douce.'),
  afroForet('Afro · Forêt', 'Vert profond, or et fond sauge.'),
  afroSavane('Afro · Savane', 'Ocre, bordeaux et sable mat.'),
  afroOcean('Afro · Océan', 'Bleu pétrole, corail et brume bleutée.'),
  tech('Tech', 'Graphite, cyan et violet, dense et précis.'),
  deo('Déo', 'Bordeaux, laiton et crème, chaleureux et posé.'),
  custom('Personnalisé', 'Votre primaire, votre accent, votre fond.');

  const AppThemePreset(this.label, this.description);
  final String label;
  final String description;
}

enum AppMotif {
  none('Sans motif'),
  woven('Tissage'),
  botanical('Végétal'),
  geometric('Géométrique');

  const AppMotif(this.label);
  final String label;
}

class AppPreferences {
  const AppPreferences({
    this.themeMode = ThemeMode.system,
    this.navigationLayout = NavigationLayout.collapsibleSidebar,
    this.simpleMode = true,
    this.themePreset = AppThemePreset.afro,
    this.customPrimary = 0xFF3159CE,
    this.customAccent = 0xFF24745E,
    this.customBackground = 0xFFF3F6FA,
    this.motif = AppMotif.woven,
    this.motifIntensity = .35,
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

  Color get customPrimaryColor => Color(customPrimary);
  Color get customAccentColor => Color(customAccent);
  Color get customBackgroundColor => Color(customBackground);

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
  }) => AppPreferences(
    themeMode: themeMode ?? this.themeMode,
    navigationLayout: navigationLayout ?? this.navigationLayout,
    simpleMode: simpleMode ?? this.simpleMode,
    themePreset: themePreset ?? this.themePreset,
    customPrimary: customPrimary ?? this.customPrimary,
    customAccent: customAccent ?? this.customAccent,
    customBackground: customBackground ?? this.customBackground,
    motif: motif ?? this.motif,
    motifIntensity: (motifIntensity ?? this.motifIntensity).clamp(0, 1),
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
  };

  factory AppPreferences.fromJson(Map<String, dynamic> j) => AppPreferences(
    themeMode: ThemeMode.values.byName(j['themeMode'] ?? ThemeMode.system.name),
    navigationLayout: NavigationLayout.values.byName(
      j['navigationLayout'] ?? NavigationLayout.collapsibleSidebar.name,
    ),
    simpleMode: j['simpleMode'] ?? true,
    themePreset: AppThemePreset.values.byName(
      j['themePreset'] ?? AppThemePreset.afro.name,
    ),
    customPrimary: (j['customPrimary'] as num?)?.toInt() ?? 0xFF3159CE,
    customAccent: (j['customAccent'] as num?)?.toInt() ?? 0xFF24745E,
    customBackground: (j['customBackground'] as num?)?.toInt() ?? 0xFFF3F6FA,
    motif: AppMotif.values.firstWhere(
      (motif) => motif.name == j['motif'],
      orElse: () => AppMotif.woven,
    ),
    motifIntensity: ((j['motifIntensity'] as num?)?.toDouble() ?? .35).clamp(
      0,
      1,
    ),
  );
}
