import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_theme.dart';
import '../../controllers/app_preferences_controller.dart';
import '../../models/app_preferences.dart';
import '../widgets/prinvesta_logo.dart';
import '../widgets/sensitive_action_dialog.dart';
import 'motif_settings.dart';

Future<void> showAppearanceDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const AppearanceDialog(),
);

class AppearanceDialog extends ConsumerWidget {
  const AppearanceDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences =
        ref.watch(appPreferencesProvider).value ?? const AppPreferences();
    final palette = context.appColors;
    final compactPicker = MediaQuery.sizeOf(context).width < 430;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 22),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 760,
          maxHeight: MediaQuery.sizeOf(context).height * .9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DialogHeader(onClose: () => Navigator.pop(context)),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _SectionTitle(
                      'Taille de l’interface',
                      'Agrandit les textes, icônes, boutons et formulaires ensemble. Automatique adapte les grands écrans et les TV.',
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<InterfaceScale>(
                      key: ValueKey(preferences.interfaceScale),
                      initialValue: preferences.interfaceScale,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Affichage'),
                      items: [
                        for (final scale in InterfaceScale.values)
                          DropdownMenuItem(
                            value: scale,
                            child: Text(scale.label),
                          ),
                      ],
                      onChanged: (scale) {
                        if (scale != null) {
                          ref
                              .read(appPreferencesProvider.notifier)
                              .setInterfaceScale(scale);
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                    const _SectionTitle(
                      'Mode d’affichage',
                      'Choisissez si Prinvesta suit le système ou garde un mode clair ou sombre.',
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: const Icon(Icons.brightness_auto_outlined),
                          label: compactPicker ? null : const Text('Système'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: const Icon(Icons.light_mode_outlined),
                          label: compactPicker ? null : const Text('Clair'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: const Icon(Icons.dark_mode_outlined),
                          label: compactPicker ? null : const Text('Sombre'),
                        ),
                      ],
                      selected: {preferences.themeMode},
                      onSelectionChanged: (selection) => ref
                          .read(appPreferencesProvider.notifier)
                          .setThemeMode(selection.first),
                    ),
                    const SizedBox(height: 24),
                    const _SectionTitle(
                      'Palette',
                      'Quatre univers travaillés clair/sombre, plus votre palette personnalisée.',
                    ),
                    if (!curatedThemePresets.contains(
                      preferences.themePreset,
                    )) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Color.alphaBlend(
                            palette.secondary.withValues(alpha: .10),
                            palette.surface,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: palette.secondary.withValues(alpha: .28),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.history_rounded,
                              size: 17,
                              color: palette.secondary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Palette enregistrée : ${preferences.themePreset.label} — conservée jusqu’à un nouveau choix.',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 640
                            ? 3
                            : constraints.maxWidth >= 380
                            ? 2
                            : 1;
                        final width =
                            (constraints.maxWidth - (columns - 1) * 10) /
                            columns;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final preset in curatedThemePresets)
                              _PresetCard(
                                width: width,
                                preset: preset,
                                preferences: preferences,
                                selected: preferences.themePreset == preset,
                                onTap: () => ref
                                    .read(appPreferencesProvider.notifier)
                                    .setThemePreset(preset),
                              ),
                          ],
                        );
                      },
                    ),
                    if (preferences.themePreset == AppThemePreset.custom) ...[
                      const SizedBox(height: 14),
                      _CustomPalette(
                        preferences: preferences,
                        onChanged: (primary, accent, background) => ref
                            .read(appPreferencesProvider.notifier)
                            .setCustomPalette(
                              primary: primary,
                              accent: accent,
                              background: background,
                            ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    const MotifSettings(),
                    const SizedBox(height: 24),
                    const _SectionTitle(
                      'Navigation sur ordinateur',
                      'La barre du haut reste disponible sur grand écran. Les deux sidebars s’adaptent automatiquement aux fenêtres plus étroites.',
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 620
                            ? 3
                            : constraints.maxWidth >= 380
                            ? 2
                            : 1;
                        final width =
                            (constraints.maxWidth - (columns - 1) * 10) /
                            columns;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final layout in NavigationLayout.values)
                              _LayoutCard(
                                width: width,
                                layout: layout,
                                selected:
                                    preferences.navigationLayout == layout,
                                onTap: () => ref
                                    .read(appPreferencesProvider.notifier)
                                    .setNavigationLayout(layout),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    Material(
                      color: palette.fill,
                      shape: RoundedRectangleBorder(
                        side: BorderSide(color: palette.line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SwitchListTile.adaptive(
                        value: preferences.simpleMode,
                        onChanged: (value) => ref
                            .read(appPreferencesProvider.notifier)
                            .setSimpleMode(value),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 2,
                        ),
                        title: const Text('Mode simple'),
                        subtitle: const Text(
                          'Garde les outils avancés dans Plus et allège le menu principal.',
                        ),
                        secondary: Icon(
                          preferences.simpleMode
                              ? Icons.auto_awesome_outlined
                              : Icons.tune,
                          color: palette.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border(top: BorderSide(color: palette.line)),
              ),
              child: OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: 12,
                overflowSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () async {
                      if (!await confirmSensitiveAction(
                        context,
                        'Rétablir l’apparence par défaut ?',
                        'Le thème, les couleurs, les motifs, le menu et le mode simple seront rétablis. Aucune donnée financière ne sera effacée.',
                        phrase: 'RETABLIR',
                      )) {
                        return;
                      }
                      await ref
                          .read(appPreferencesProvider.notifier)
                          .resetAppearance();
                    },
                    child: const Text('Rétablir l’apparence'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Terminé'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogHeader extends StatelessWidget {
  const _DialogHeader({required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 16),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(bottom: BorderSide(color: palette.line)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: palette.primary.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.palette_outlined, color: palette.primary),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Apparence',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 2),
                Text(
                  'Palettes, couleurs et disposition du menu',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Fermer',
            onPressed: onClose,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, this.description);
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 3),
      Text(
        description,
        style: TextStyle(fontSize: 12, color: context.appColors.muted),
      ),
    ],
  );
}

class _PresetCard extends StatelessWidget {
  const _PresetCard({
    required this.width,
    required this.preset,
    required this.preferences,
    required this.selected,
    required this.onTap,
  });

  final double width;
  final AppThemePreset preset;
  final AppPreferences preferences;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final light = buildTheme(
      preset: preset,
      customPrimary: preferences.customPrimary,
      customAccent: preferences.customAccent,
      customBackground: preferences.customBackground,
    ).extension<AppPalette>()!;
    final dark = buildTheme(
      brightness: Brightness.dark,
      preset: preset,
      customPrimary: preferences.customPrimary,
      customAccent: preferences.customAccent,
      customBackground: preferences.customBackground,
    ).extension<AppPalette>()!;
    return SizedBox(
      width: width,
      child: Material(
        color: selected
            ? palette.primary.withValues(alpha: .09)
            : palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? palette.primary : palette.line,
            width: selected ? 1.6 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _MiniPalette(palette: light, label: 'Clair'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MiniPalette(palette: dark, label: 'Sombre'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        preset.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: palette.ink,
                        ),
                      ),
                    ),
                    if (selected)
                      Icon(
                        Icons.check_circle,
                        size: 19,
                        color: palette.primary,
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  preset.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: palette.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniPalette extends StatelessWidget {
  const _MiniPalette({required this.palette, required this.label});
  final AppPalette palette;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    height: 52,
    padding: const EdgeInsets.all(7),
    decoration: BoxDecoration(
      color: palette.background,
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: palette.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: palette.primary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 3),
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: palette.secondary,
                shape: BoxShape.circle,
              ),
            ),
            const Spacer(),
            Text(
              label,
              style: TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.w600,
                color: palette.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: palette.line),
            ),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: FractionallySizedBox(
              widthFactor: .55,
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: palette.ink.withValues(alpha: .28),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _LayoutCard extends StatelessWidget {
  const _LayoutCard({
    required this.width,
    required this.layout,
    required this.selected,
    required this.onTap,
  });

  final double width;
  final NavigationLayout layout;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final subtitle = switch (layout) {
      NavigationLayout.topBar => 'Menu horizontal, idéal plein écran',
      NavigationLayout.compactSidebar => 'Icônes seules, gagne de la place',
      NavigationLayout.collapsibleSidebar => 'Repliable, labels au besoin',
    };
    return SizedBox(
      width: width,
      child: Material(
        color: selected
            ? palette.primary.withValues(alpha: .09)
            : palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? palette.primary : palette.line,
            width: selected ? 1.6 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _LayoutPreview(layout: layout, color: palette.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              layout.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: palette.ink,
                              ),
                            ),
                          ),
                          if (selected)
                            Icon(
                              Icons.check_circle,
                              size: 17,
                              color: palette.primary,
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10.5, color: palette.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LayoutPreview extends StatelessWidget {
  const _LayoutPreview({required this.layout, required this.color});
  final NavigationLayout layout;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final sidebarWidth = layout == NavigationLayout.compactSidebar
        ? 10.0
        : 16.0;
    return Container(
      width: 52,
      height: 38,
      decoration: BoxDecoration(
        color: palette.fill,
        border: Border.all(color: palette.line),
        borderRadius: BorderRadius.circular(6),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (layout == NavigationLayout.topBar)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 9,
              child: ColoredBox(color: color.withValues(alpha: .32)),
            )
          else
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: sidebarWidth,
              child: ColoredBox(color: color.withValues(alpha: .32)),
            ),
          for (var i = 0; i < 3; i++)
            Positioned(
              left: layout == NavigationLayout.topBar ? 8 : sidebarWidth + 6,
              right: 7,
              top: (layout == NavigationLayout.topBar ? 15 : 7) + i * 6,
              height: 3,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.ink.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CustomPalette extends StatelessWidget {
  const _CustomPalette({required this.preferences, required this.onChanged});

  final AppPreferences preferences;
  final void Function(int? primary, int? accent, int? background) onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: context.appColors.fill,
      border: Border.all(color: context.appColors.line),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Vos couleurs et votre logo',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: context.appColors.ink,
          ),
        ),
        const SizedBox(height: 12),
        const Align(
          alignment: Alignment.centerLeft,
          child: PrinvestaLogo(markSize: 42, textSize: 22),
        ),
        const SizedBox(height: 16),
        _ColorRow(
          label: 'Couleur principale',
          help: 'Logo, boutons et sélection',
          color: preferences.customPrimaryColor,
          onTap: () async {
            final color = await showPrinvestaColorPicker(
              context,
              title: 'Couleur principale',
              initial: preferences.customPrimaryColor,
            );
            if (color != null) onChanged(color.toARGB32(), null, null);
          },
        ),
        const SizedBox(height: 8),
        _ColorRow(
          label: 'Couleur secondaire',
          help: 'Signe du logo et accents complémentaires',
          color: preferences.customAccentColor,
          onTap: () async {
            final color = await showPrinvestaColorPicker(
              context,
              title: 'Couleur secondaire',
              initial: preferences.customAccentColor,
            );
            if (color != null) onChanged(null, color.toARGB32(), null);
          },
        ),
        const SizedBox(height: 8),
        Text(
          'Fonds recommandés',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 6),
        const Text(
          'Les fonds sont limités à des teintes douces. Les couleurs trop peu contrastées sont ajustées pour garder le texte et les boutons lisibles.',
          style: TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final background in AppBackgroundPreset.values)
              ChoiceChip(
                avatar: CircleAvatar(
                  backgroundColor: Color(background.colorValue),
                ),
                label: Text(background.label),
                selected:
                    preferences.customBackgroundColor ==
                    Color(background.colorValue),
                onSelected: (_) => onChanged(null, null, background.colorValue),
              ),
          ],
        ),
      ],
    ),
  );
}

class _ColorRow extends StatelessWidget {
  const _ColorRow({
    required this.label,
    required this.help,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String help;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: BorderSide(color: palette.line),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: Row(
            children: [
              Container(
                width: 31,
                height: 31,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.ink.withValues(alpha: .18)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: palette.ink,
                      ),
                    ),
                    Text(
                      '$help · ${_hex(color)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: palette.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.edit_outlined, size: 18, color: palette.primary),
            ],
          ),
        ),
      ),
    );
  }
}

Future<Color?> showPrinvestaColorPicker(
  BuildContext context, {
  required String title,
  required Color initial,
}) => showDialog<Color>(
  context: context,
  builder: (_) => _ColorPickerDialog(title: title, initial: initial),
);

class _ColorPickerDialog extends StatefulWidget {
  const _ColorPickerDialog({required this.title, required this.initial});
  final String title;
  final Color initial;

  @override
  State<_ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<_ColorPickerDialog> {
  late HSVColor _hsv = HSVColor.fromColor(widget.initial);

  Color get _color => _hsv.toColor();

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final foreground = _color.computeLuminance() > .55
        ? Colors.black
        : Colors.white;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fermer',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                height: 74,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _color,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.line),
                ),
                child: Text(
                  _hex(_color),
                  style: TextStyle(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .8,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _hsvSlider(
                label: 'Teinte',
                value: _hsv.hue,
                max: 360,
                display: '${_hsv.hue.round()}°',
                onChanged: (value) =>
                    setState(() => _hsv = _hsv.withHue(value)),
              ),
              _hsvSlider(
                label: 'Saturation',
                value: _hsv.saturation,
                max: 1,
                display: '${(_hsv.saturation * 100).round()} %',
                onChanged: (value) =>
                    setState(() => _hsv = _hsv.withSaturation(value)),
              ),
              _hsvSlider(
                label: 'Luminosité',
                value: _hsv.value,
                max: 1,
                display: '${(_hsv.value * 100).round()} %',
                onChanged: (value) =>
                    setState(() => _hsv = _hsv.withValue(value)),
              ),
              const SizedBox(height: 10),
              Text(
                'Raccourcis',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: palette.muted,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final color in _colorShortcuts)
                    Tooltip(
                      message: _hex(color),
                      child: InkWell(
                        onTap: () =>
                            setState(() => _hsv = HSVColor.fromColor(color)),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: palette.ink.withValues(alpha: .18),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, _color),
                    child: const Text('Choisir'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hsvSlider({
    required String label,
    required double value,
    required double max,
    required String display,
    required ValueChanged<double> onChanged,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12))),
          Text(
            display,
            style: TextStyle(
              fontSize: 11,
              color: context.appColors.muted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
      Slider(value: value, max: max, onChanged: onChanged),
    ],
  );
}

String _hex(Color color) =>
    '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

const _colorShortcuts = <Color>[
  Color(0xFF3159CE),
  Color(0xFF1D3557),
  Color(0xFF0E7490),
  Color(0xFF0F766E),
  Color(0xFF24745E),
  Color(0xFF15803D),
  Color(0xFFB7822F),
  Color(0xFFAE7416),
  Color(0xFFB45309),
  Color(0xFF8A3B4A),
  Color(0xFFB23A48),
  Color(0xFFBE123C),
  Color(0xFF6D28D9),
  Color(0xFF7C3AED),
  Color(0xFFA78BFA),
  Color(0xFF0F172A),
  Color(0xFF203855),
  Color(0xFF64748B),
  Color(0xFFF3F6FA),
  Color(0xFFFBF5F1),
  Color(0xFFF1EEE6),
  Color(0xFF111B2B),
  Color(0xFF171012),
  Color(0xFF080C12),
];
