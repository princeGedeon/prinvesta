import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../controllers/app_preferences_controller.dart';
import '../../controllers/finance_controller.dart';
import '../../models/app_preferences.dart';
import '../widgets/page_widgets.dart';
import 'destinations.dart';

const _simplePaths = {
  '/documents',
  '/budgets',
  '/commitments/fixedCharge',
  '/reminders',
  '/import-export',
  '/settings',
};

class MoreView extends ConsumerWidget {
  const MoreView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences =
        ref.watch(appPreferencesProvider).value ?? const AppPreferences();
    final business =
        ref
            .watch(financeControllerProvider)
            .value
            ?.settings
            .organization
            .professional ??
        false;
    final items = appDestinations
        .where(
          (d) =>
              !primaryDestinations.any((p) => p.path == d.path) ||
              (!preferences.simpleMode && _simplePaths.contains(d.path)),
        )
        .where(
          (d) => preferences.simpleMode
              ? _simplePaths.contains(d.path) ||
                    (business &&
                        [
                          '/commitments/debt',
                          '/commitments/loan',
                          '/commitments/savingsGoal',
                        ].contains(d.path))
              : !business ||
                    ![
                      '/family',
                      '/donations',
                      '/commitments/tontine',
                    ].contains(d.path),
        )
        .toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
        final columns = constraints.maxWidth >= 1080
            ? 5
            : constraints.maxWidth >= 820
            ? 4
            : constraints.maxWidth >= 520
            ? 3
            : 2;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeading(
                'Plus',
                preferences.simpleMode
                    ? 'Les outils essentiels, sans encombrer l’accueil.'
                    : 'Tous vos outils, regroupés au même endroit.',
                action: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Mode simple',
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                    Switch(
                      value: preferences.simpleMode,
                      onChanged: (value) => ref
                          .read(appPreferencesProvider.notifier)
                          .setSimpleMode(value),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: (88 * scale).clamp(88, 132),
                ),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final visual = destinationVisual(item.path, item.icon);
                  return _MoreTile(
                    label: business
                        ? switch (item.path) {
                            '/commitments/debt' => 'Dettes et emprunts',
                            '/commitments/loan' => 'Avances et prêts accordés',
                            '/commitments/savingsGoal' => 'Réserves et projets',
                            '/commitments/fixedCharge' => 'Charges récurrentes',
                            _ => item.label,
                          }
                        : item.label,
                    icon: visual.icon,
                    color: visual.color,
                    onTap: () => context.go(item.path),
                  );
                },
              ),
              const SizedBox(height: 22),
              const Text(
                'Vos données restent sur cet appareil. Utilisez le menu de session en haut à droite pour verrouiller ou vous déconnecter.',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: .20)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withValues(alpha: .09), palette.surface],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
