import 'package:material_ui/material_ui.dart';

enum NavigationLayout {
  topBar('Barre du haut'),
  compactSidebar('Sidebar compacte'),
  collapsibleSidebar('Sidebar repliable');

  const NavigationLayout(this.label);
  final String label;
}

class AppPreferences {
  const AppPreferences({
    this.themeMode = ThemeMode.system,
    this.navigationLayout = NavigationLayout.collapsibleSidebar,
    this.simpleMode = true,
  });

  final ThemeMode themeMode;
  final NavigationLayout navigationLayout;
  final bool simpleMode;

  AppPreferences copyWith({
    ThemeMode? themeMode,
    NavigationLayout? navigationLayout,
    bool? simpleMode,
  }) => AppPreferences(
    themeMode: themeMode ?? this.themeMode,
    navigationLayout: navigationLayout ?? this.navigationLayout,
    simpleMode: simpleMode ?? this.simpleMode,
  );

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode.name,
    'navigationLayout': navigationLayout.name,
    'simpleMode': simpleMode,
  };

  factory AppPreferences.fromJson(Map<String, dynamic> j) => AppPreferences(
    themeMode: ThemeMode.values.byName(j['themeMode'] ?? ThemeMode.system.name),
    navigationLayout: NavigationLayout.values.byName(
      j['navigationLayout'] ?? NavigationLayout.collapsibleSidebar.name,
    ),
    simpleMode: j['simpleMode'] ?? true,
  );
}
