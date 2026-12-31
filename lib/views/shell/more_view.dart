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
        final columns = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 560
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
              const SizedBox(height: 18),
              GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.15,
                children: [
                  for (final item in items)
                    _MoreTile(
                      label: business
                          ? switch (item.path) {
                              '/commitments/debt' => 'Dettes et emprunts',
                              '/commitments/loan' =>
                                'Avances et prêts accordés',
                              '/commitments/savingsGoal' =>
                                'Réserves et projets',
                              '/commitments/fixedCharge' =>
                                'Charges récurrentes',
                              _ => item.label,
                            }
                          : item.label,
                      icon: item.icon,
                      onTap: () => context.go(item.path),
                    ),
                ],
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
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: scheme.primary, size: 21),
              ),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
