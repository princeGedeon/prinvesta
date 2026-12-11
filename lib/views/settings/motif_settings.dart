import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../controllers/app_preferences_controller.dart';
import '../../models/app_preferences.dart';
import '../widgets/motif_surface.dart';

class MotifSettings extends ConsumerStatefulWidget {
  const MotifSettings({super.key});

  @override
  ConsumerState<MotifSettings> createState() => _MotifSettingsState();
}

class _MotifSettingsState extends ConsumerState<MotifSettings> {
  double? _draftIntensity;

  @override
  Widget build(BuildContext context) {
    final preferences =
        ref.watch(appPreferencesProvider).value ?? const AppPreferences();
    final palette = context.appColors;
    final intensity = _draftIntensity ?? preferences.motifIntensity;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Motifs et ambiance',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Doux, structuré ou neutre : composez votre style. Chaque motif se combine avec toutes les palettes, pour tout le monde.',
          style: TextStyle(fontSize: 12, color: palette.muted),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 600 ? 4 : 2;
            final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final motif in AppMotif.values)
                  SizedBox(
                    width: width,
                    child: Semantics(
                      selected: preferences.motif == motif,
                      button: true,
                      child: Material(
                        color: palette.fill,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(
                            color: preferences.motif == motif
                                ? palette.primary
                                : palette.line,
                            width: preferences.motif == motif ? 1.6 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => ref
                              .read(appPreferencesProvider.notifier)
                              .setMotif(motif),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              MotifSurface(
                                motif: motif,
                                intensity: intensity,
                                child: const SizedBox(height: 64),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(10),
                                child: Text(
                                  motif.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: palette.ink,
                                    fontWeight: preferences.motif == motif
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (preferences.motif != AppMotif.none) ...[
          const SizedBox(height: 12),
          Text(
            'Intensité du motif : ${(intensity * 100).round()} %',
            style: TextStyle(fontSize: 12, color: palette.muted),
          ),
          Slider(
            value: intensity,
            divisions: 20,
            semanticFormatterCallback: (value) => '${(value * 100).round()} %',
            onChanged: (value) => setState(() => _draftIntensity = value),
            onChangeEnd: (value) {
              ref
                  .read(appPreferencesProvider.notifier)
                  .setMotifIntensity(value);
              setState(() => _draftIntensity = null);
            },
          ),
        ],
      ],
    );
  }
}
