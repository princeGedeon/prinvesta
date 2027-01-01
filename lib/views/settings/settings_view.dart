import 'dart:io';

import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_theme.dart';
import '../../controllers/app_preferences_controller.dart';
import '../../controllers/finance_controller.dart';
import '../../controllers/reminder_controller.dart';
import '../../controllers/session_controller.dart';
import '../../models/app_preferences.dart';
import '../../models/finance_data.dart';
import '../widgets/category_visuals.dart';
import '../widgets/page_widgets.dart';
import '../widgets/prinvesta_logo.dart';
import '../widgets/record_editor.dart';
import 'appearance_dialog.dart';
import 'category_editor.dart';
import 'data_safety_settings.dart';
import 'organization_settings.dart';

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => FinanceBody(
    builder: (context, ref, data, month) {
      final settings = data.settings;
      final preferences =
          ref.watch(appPreferencesProvider).value ?? const AppPreferences();
      return PageContent(
        children: [
          _SettingsHero(data: data, preferences: preferences),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoColumns = constraints.maxWidth >= 980;
              const gap = 18.0;
              final width = twoColumns
                  ? (constraints.maxWidth - gap) / 2
                  : constraints.maxWidth;
              Widget cell(Widget child) => SizedBox(width: width, child: child);
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  cell(OrganizationSettings(data: data)),
                  cell(
                    _AppearanceCard(
                      preferences: preferences,
                      onEdit: () => showAppearanceDialog(context),
                    ),
                  ),
                  cell(
                    _DonationCard(
                      settings: settings,
                      onEdit: () => _donationRules(context, ref, data),
                    ),
                  ),
                  cell(
                    _RemindersCard(
                      settings: settings,
                      onEdit: () => _reminders(context, ref, data),
                      onPlanning: () => _planningSettings(context, ref, data),
                      onTest: () => perform(context, () async {
                        final granted = await ref
                            .read(notificationServiceProvider)
                            .requestPermission();
                        if (!granted) {
                          throw const FormatException(
                            'Autorisez les notifications dans les paramètres Android.',
                          );
                        }
                        await ref
                            .read(notificationServiceProvider)
                            .test(
                              sound: settings.notificationSound,
                              vibration: settings.notificationVibration,
                            );
                      }, success: 'Notification de test demandée au système.'),
                    ),
                  ),
                  cell(
                    _CurrencyCard(
                      settings: settings,
                      onCurrency: () => _currency(context, ref, data),
                      onRates: () => _rates(context, ref, data),
                    ),
                  ),
                  cell(
                    _AllocationCard(
                      settings: settings,
                      onEdit: () => showRecordEditor(
                        context,
                        title: 'Répartition de référence',
                        description: 'Les pourcentages doivent totaliser 100. Ils servent de repères, pas de paiements automatiques.',
                        fields: [
                          EditorField(
                            'needsPercent',
                            'Besoins (%)',
                            kind: FieldKind.integer,
                            initial: settings.needsPercent,
                          ),
                          EditorField(
                            'wantsPercent',
                            'Envies (%)',
                            kind: FieldKind.integer,
                            initial: settings.wantsPercent,
                          ),
                          EditorField(
                            'savingsPercent',
                            'Épargne (%)',
                            kind: FieldKind.integer,
                            initial: settings.savingsPercent,
                          ),
                          EditorField(
                            'donationsPercent',
                            'Dons (%)',
                            kind: FieldKind.integer,
                            initial: settings.donationsPercent,
                          ),
                          EditorField(
                            'alertPercent',
                            'Alerte d’enveloppe (%)',
                            kind: FieldKind.integer,
                            initial: settings.alertPercent,
                          ),
                        ],
                        onSave: (v) => ref
                            .read(financeControllerProvider.notifier)
                            .saveSettings(
                              SettingsModel.fromJson({
                                ...settings.toJson(),
                                ...v,
                              }),
                            ),
                      ),
                    ),
                  ),
                  cell(const _SecuritySettings()),
                  cell(const DataSafetySettings()),
                ],
              );
            },
          ),
          _CategorySettings(data: data),
          const InfoBanner(
            'Les profils ont des bases SQLite distinctes. Le contenu financier est chiffré par AES-256-GCM ; le nom du profil et les identifiants techniques restent visibles. Les exports XLSX, CSV et PDF sont en clair.',
          ),
        ],
      );
    },
  );
  Future<void> _currency(
    BuildContext context,
    WidgetRef ref,
    FinanceData data,
  ) {
    final s = data.settings;
    return showRecordEditor(
      context,
      title: 'Devise principale',
      description: 'Elle est utilisée pour les totaux et les nouveaux comptes. Les comptes existants conservent leur devise.',
      fields: [
        EditorField(
          'defaultCurrency',
          'Devise',
          kind: FieldKind.choice,
          initial: s.defaultCurrency.code,
          choices: {for (final c in Currency.values) c.code: c.description},
        ),
      ],
      onSave: (v) => ref
          .read(financeControllerProvider.notifier)
          .saveSettings(
            SettingsModel.fromJson({
              ...s.toJson(),
              'defaultCurrency': v['defaultCurrency'],
            }),
          ),
    );
  }

  Future<void> _rates(BuildContext context, WidgetRef ref, FinanceData data) {
    final s = data.settings;
    return showRecordEditor(
      context,
      title: 'Taux de change',
      description: 'Indiquez combien de FCFA vaut une unité de devise. Ces taux servent uniquement aux conversions d’affichage et aux totaux.',
      fields: [
        EditorField(
          'eurRate',
          '1 euro en FCFA',
          kind: FieldKind.decimal,
          initial: s.eurRate,
        ),
        EditorField(
          'usdRate',
          '1 dollar en FCFA',
          kind: FieldKind.decimal,
          initial: s.usdRate,
        ),
      ],
      onSave: (v) => ref
          .read(financeControllerProvider.notifier)
          .saveSettings(
            SettingsModel.fromJson({
              ...s.toJson(),
              'eurRate': v['eurRate'],
              'usdRate': v['usdRate'],
            }),
          ),
    );
  }

  Future<void> _donationRules(
    BuildContext context,
    WidgetRef ref,
    FinanceData data,
  ) {
    final s = data.settings;
    return showRecordEditor(
      context,
      title: 'Règle de dîme et dons',
      description: 'Une règle datée s’ajoute à l’historique. Choisir une date passée recalculera les dons depuis cette date.',
      fields: [
        EditorField(
          'rate',
          'Taux en points de base (1000 = 10 %)',
          kind: FieldKind.integer,
          initial: s.rateAt(DateTime.now()),
          help: '0 désactive les nouvelles réserves.',
        ),
        EditorField(
          'from',
          'Date d’effet de ce taux',
          kind: FieldKind.date,
          initial: DateTime.now(),
        ),
        EditorField(
          'carryDonations',
          'Reporter les restes et avances entre les mois',
          kind: FieldKind.toggle,
          initial: s.carryDonations,
        ),
        EditorField(
          'openingDonationDue',
          'Dons restant à verser avant le début du suivi',
          kind: FieldKind.money,
          initial: s.openingDonationDue,
        ),
        EditorField(
          'reminderDay',
          'Jour du rappel mensuel (1 à 31)',
          kind: FieldKind.integer,
          initial: s.reminderDay,
        ),
      ],
      onSave: (v) async {
        final date = v['from'] as DateTime;
        final rules = [
          ...s.titheRules.where((r) => r.from != date),
          TitheRule(from: date, basisPoints: v['rate']),
        ];
        await ref
            .read(financeControllerProvider.notifier)
            .saveSettings(
              SettingsModel.fromJson({
                ...s.toJson(),
                'titheRules': rules.map((r) => r.toJson()).toList(),
                'carryDonations': v['carryDonations'],
                'openingDonationDue': v['openingDonationDue'],
                'reminderDay': v['reminderDay'],
              }),
            );
      },
    );
  }

  Future<void> _planningSettings(
    BuildContext context,
    WidgetRef ref,
    FinanceData data,
  ) {
    final s = data.settings;
    return showRecordEditor(
      context,
      title: 'Planification, notifications et son',
      description: 'Les échéances automatiques sont comptabilisées à l’ouverture sur Windows et par le worker Android en arrière-plan. L’identifiant déterministe empêche tout doublon.',
      fields: [
        EditorField(
          'planningDefaultMode',
          'Traitement par défaut',
          kind: FieldKind.choice,
          initial: s.planningDefaultMode.name,
          choices: {
            for (final mode in PlanActionMode.values) mode.name: mode.label,
          },
        ),
        EditorField(
          'backgroundSyncEnabled',
          'Synchroniser en arrière-plan sur Android',
          kind: FieldKind.toggle,
          initial: s.backgroundSyncEnabled,
        ),
        EditorField(
          'notificationsEnabled',
          'Activer les notifications système',
          kind: FieldKind.toggle,
          initial: s.notificationsEnabled,
        ),
        EditorField(
          'notificationSound',
          'Jouer un son',
          kind: FieldKind.toggle,
          initial: s.notificationSound,
        ),
        EditorField(
          'notificationVibration',
          'Vibrer sur Android',
          kind: FieldKind.toggle,
          initial: s.notificationVibration,
        ),
        EditorField(
          'reminderHour',
          'Heure des rappels (0 à 23)',
          kind: FieldKind.integer,
          initial: s.reminderHour,
        ),
        EditorField(
          'leadDays',
          'Préavis en jours (0 à 30)',
          kind: FieldKind.integer,
          initial: s.leadDays,
        ),
      ],
      onSave: (v) async {
        final hour = v['reminderHour'] as int;
        final lead = v['leadDays'] as int;
        if (hour < 0 || hour > 23 || lead < 0 || lead > 30) {
          throw const FormatException('Heure ou préavis invalide.');
        }
        if (v['notificationsEnabled'] == true && !s.notificationsEnabled) {
          if (!await ref
              .read(notificationServiceProvider)
              .requestPermission()) {
            throw const FormatException(
              'Les notifications n’ont pas été autorisées. Le centre de rappels reste disponible.',
            );
          }
        }
        await ref
            .read(financeControllerProvider.notifier)
            .saveSettings(SettingsModel.fromJson({...s.toJson(), ...v}));
      },
    );
  }

  Future<void> _reminders(
    BuildContext context,
    WidgetRef ref,
    FinanceData data,
  ) {
    final s = data.settings;
    return showRecordEditor(
      context,
      title: 'Rappels et notifications',
      fields: [
        EditorField(
          'notificationsEnabled',
          'Activer les notifications système',
          kind: FieldKind.toggle,
          initial: s.notificationsEnabled,
        ),
        EditorField(
          'dailyReminder',
          'Rappel quotidien de saisie',
          kind: FieldKind.toggle,
          initial: s.dailyReminder,
        ),
        EditorField(
          'reminderHour',
          'Heure des rappels (0 à 23)',
          kind: FieldKind.integer,
          initial: s.reminderHour,
        ),
        EditorField(
          'leadDays',
          'Prévenir combien de jours avant ? (0 à 30)',
          kind: FieldKind.integer,
          initial: s.leadDays,
        ),
      ],
      onSave: (v) async {
        if (v['notificationsEnabled'] == true && !s.notificationsEnabled) {
          if (!await ref
              .read(notificationServiceProvider)
              .requestPermission()) {
            throw const FormatException(
              'Les notifications n’ont pas été autorisées. Le centre de rappels reste disponible.',
            );
          }
        }
        await ref
            .read(financeControllerProvider.notifier)
            .saveSettings(SettingsModel.fromJson({...s.toJson(), ...v}));
      },
    );
  }
}

class _SettingsHero extends StatelessWidget {
  const _SettingsHero({required this.data, required this.preferences});
  final FinanceData data;
  final AppPreferences preferences;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final business = data.settings.organization.professional;
    final accent = dark
        ? Color.lerp(
            business ? const Color(0xFF0E7490) : const Color(0xFF7C5CC4),
            Colors.white,
            .30,
          )!
        : business
        ? const Color(0xFF0E7490)
        : const Color(0xFF7C5CC4);
    final modeLabel = switch (preferences.themeMode) {
      ThemeMode.system => 'Système',
      ThemeMode.light => 'Clair',
      ThemeMode.dark => 'Sombre',
    };
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(accent.withValues(alpha: .16), palette.surface),
            Color.alphaBlend(
              palette.secondary.withValues(alpha: .07),
              palette.surface,
            ),
          ],
        ),
        border: Border.all(color: accent.withValues(alpha: .26)),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 14,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const PrinvestaMark(size: 48, glow: true),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Paramètres',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Vos réglages essentiels, organisés en blocs simples.',
                  style: TextStyle(color: palette.muted),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _InfoChip(
                      icon:
                          data.settings.organization.kind ==
                              ProfileKind.personal
                          ? Icons.person_outline
                          : Icons.business_center_outlined,
                      label: data.settings.organization.kind.label,
                      color: accent,
                    ),
                    _InfoChip(
                      icon: Icons.palette_outlined,
                      label: preferences.themePreset.label,
                      color: accent,
                    ),
                    _InfoChip(
                      icon: preferences.themeMode == ThemeMode.dark
                          ? Icons.dark_mode_outlined
                          : preferences.themeMode == ThemeMode.light
                          ? Icons.light_mode_outlined
                          : Icons.brightness_auto_outlined,
                      label: modeLabel,
                      color: accent,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({required this.preferences, required this.onEdit});
  final AppPreferences preferences;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF6D4AA8);
    final mode = switch (preferences.themeMode) {
      ThemeMode.system => 'Système',
      ThemeMode.light => 'Clair',
      ThemeMode.dark => 'Sombre',
    };
    return SectionCard(
      title: 'Apparence',
      subtitle: 'Thème, palette et navigation.',
      icon: Icons.palette_outlined,
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoChip(
                icon: Icons.brightness_6_outlined,
                label: mode,
                color: accent,
              ),
              _InfoChip(
                icon: Icons.color_lens_outlined,
                label: preferences.themePreset.label,
                color: accent,
              ),
              _InfoChip(
                icon: Icons.view_sidebar_outlined,
                label: preferences.navigationLayout.label,
                color: accent,
              ),
              _InfoChip(
                icon: Icons.auto_awesome_outlined,
                label: preferences.simpleMode ? 'Mode simple' : 'Mode avancé',
                color: accent,
              ),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.tune, size: 18),
            label: const Text('Personnaliser l’apparence'),
          ),
        ],
      ),
    );
  }
}

class _DonationCard extends StatelessWidget {
  const _DonationCard({required this.settings, required this.onEdit});
  final SettingsModel settings;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF9333A8);
    return SectionCard(
      title: 'Dîme et dons',
      subtitle: 'Taux, rappel mensuel et report.',
      icon: Icons.volunteer_activism_outlined,
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InfoRow(
            icon: Icons.percent_outlined,
            label: 'Taux actuel',
            value:
                '${(settings.rateAt(DateTime.now()) / 100).toStringAsFixed(2)} %',
            color: accent,
          ),
          _InfoRow(
            icon: Icons.event_outlined,
            label: 'Rappel mensuel',
            value: 'le ${settings.reminderDay}',
            color: accent,
          ),
          _InfoRow(
            icon: Icons.replay_rounded,
            label: 'Report des restes',
            value: settings.carryDonations ? 'Activé' : 'Séparé',
            color: accent,
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Modifier la règle de dons'),
          ),
        ],
      ),
    );
  }
}

class _RemindersCard extends StatelessWidget {
  const _RemindersCard({
    required this.settings,
    required this.onEdit,
    required this.onPlanning,
    required this.onTest,
  });
  final SettingsModel settings;
  final VoidCallback onEdit, onPlanning, onTest;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFD9467A);
    final palette = context.appColors;
    return SectionCard(
      title: 'Rappels privés',
      subtitle: 'Échéances, heure et notification.',
      icon: Icons.notifications_none_outlined,
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InfoRow(
            icon: settings.notificationsEnabled
                ? Icons.notifications_active_outlined
                : Icons.notifications_off_outlined,
            label: 'Notifications système',
            value: settings.notificationsEnabled ? 'Activées' : 'Désactivées',
            color: accent,
          ),
          _InfoRow(
            icon: Icons.schedule_outlined,
            label: 'Heure et préavis',
            value:
                '${settings.reminderHour.toString().padLeft(2, '0')}:00 · ${settings.leadDays} j',
            color: accent,
          ),
          _InfoRow(
            icon: Icons.event_repeat_outlined,
            label: 'Planification · son',
            value:
                '${settings.planningDefaultMode.label} · ${settings.notificationSound ? 'activé' : 'coupé'}',
            color: accent,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: onEdit,
                child: const Text('Configurer'),
              ),
              OutlinedButton(
                onPressed: onPlanning,
                child: const Text('Planification et son'),
              ),
              TextButton(onPressed: onTest, child: const Text('Tester')),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Selon les autorisations du système.',
            style: TextStyle(fontSize: 11, color: palette.muted),
          ),
        ],
      ),
    );
  }
}

class _CurrencyCard extends StatelessWidget {
  const _CurrencyCard({
    required this.settings,
    required this.onCurrency,
    required this.onRates,
  });
  final SettingsModel settings;
  final VoidCallback onCurrency, onRates;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF0E7490);
    return SectionCard(
      title: 'Devises et taux',
      subtitle: 'Devise principale et conversions.',
      icon: Icons.currency_exchange_outlined,
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InfoRow(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Devise principale',
            value: settings.defaultCurrency.label,
            color: accent,
          ),
          _InfoRow(
            icon: Icons.swap_horiz_rounded,
            label: '1 EUR',
            value: '${settings.eurRate.toStringAsFixed(3)} FCFA',
            color: accent,
          ),
          _InfoRow(
            icon: Icons.swap_horiz_rounded,
            label: '1 USD',
            value: '${settings.usdRate.toStringAsFixed(3)} FCFA',
            color: accent,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: onCurrency,
                child: Text('Changer (${settings.defaultCurrency.code})'),
              ),
              OutlinedButton(
                onPressed: onRates,
                child: const Text('Ajuster les taux'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AllocationCard extends StatelessWidget {
  const _AllocationCard({required this.settings, required this.onEdit});
  final SettingsModel settings;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFD97706);
    return SectionCard(
      title: 'Répartition et alertes',
      subtitle: 'Repères indicatifs, sans paiement automatique.',
      icon: Icons.pie_chart_outline,
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoChip(
                icon: Icons.home_outlined,
                label: 'Besoins ${settings.needsPercent} %',
                color: accent,
              ),
              _InfoChip(
                icon: Icons.celebration_outlined,
                label: 'Envies ${settings.wantsPercent} %',
                color: accent,
              ),
              _InfoChip(
                icon: Icons.savings_outlined,
                label: 'Épargne ${settings.savingsPercent} %',
                color: accent,
              ),
              _InfoChip(
                icon: Icons.volunteer_activism_outlined,
                label: 'Dons ${settings.donationsPercent} %',
                color: accent,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _InfoRow(
            icon: Icons.warning_amber_rounded,
            label: 'Alerte d’enveloppe',
            value: '${settings.alertPercent} %',
            color: accent,
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Ajuster les pourcentages'),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label, this.color});
  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = color == null
        ? palette.primary
        : dark
        ? Color.lerp(color!, Colors.white, .34)!
        : color!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Color.alphaBlend(accent.withValues(alpha: .10), palette.surface),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: .22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: accent),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark ? Color.lerp(color, Colors.white, .34)! : color;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Icon(icon, size: 17, color: accent),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, color: palette.muted),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategorySettings extends ConsumerStatefulWidget {
  const _CategorySettings({required this.data});
  final FinanceData data;

  @override
  ConsumerState<_CategorySettings> createState() => _CategorySettingsState();
}

class _CategorySettingsState extends ConsumerState<_CategorySettings> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final business = data.settings.organization.professional;
    final palette = context.appColors;
    final normalized = _query.trim().toLowerCase();
    final active =
        data.categories
            .where(
              (c) =>
                  !c.archived &&
                  (normalized.isEmpty ||
                      c.name.toLowerCase().contains(normalized) ||
                      c.section.toLowerCase().contains(normalized)),
            )
            .toList()
          ..sort((a, b) => a.section.compareTo(b.section));
    final archived = data.categories
        .where(
          (c) =>
              c.archived &&
              (normalized.isEmpty ||
                  c.name.toLowerCase().contains(normalized) ||
                  c.section.toLowerCase().contains(normalized)),
        )
        .toList();
    Future<void> edit([CategoryModel? existing]) => showCategoryEditor(
      context,
      data: data,
      existing: existing,
      onSave: (category) =>
          ref.read(financeControllerProvider.notifier).saveCategory(category),
    );
    return SectionCard(
      title: business
          ? 'Catégories de l’entreprise'
          : 'Catégories personnelles',
      subtitle: 'Nom, fonction, rubrique, icône et couleur s’adaptent au profil ouvert.',
      icon: Icons.category_outlined,
      accent: const Color(0xFF3159CE),
      trailing: FilledButton.icon(
        onPressed: () => edit(),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Ajouter'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                labelText: 'Rechercher une catégorie ou rubrique',
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          const SizedBox(height: 12),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            initiallyExpanded: true,
            title: Text('${active.length} catégories actives'),
            children: [
              for (final category in active)
                _CategoryRow(category: category, onTap: () => edit(category)),
              if (active.isEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Aucune catégorie active ne correspond.',
                    style: TextStyle(color: palette.muted),
                  ),
                ),
            ],
          ),
          if (archived.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('${archived.length} catégories archivées'),
              children: [
                for (final category in archived)
                  _CategoryRow(category: category, onTap: () => edit(category)),
              ],
            ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category, required this.onTap});
  final CategoryModel category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final visual = categoryVisual(category);
    final palette = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: Color.alphaBlend(
          visual.color.withValues(alpha: .055),
          palette.surface,
        ),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: visual.color.withValues(alpha: .16)),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 2,
          ),
          dense: true,
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: visual.color.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(visual.icon, size: 20, color: visual.color),
          ),
          title: Text(category.name),
          subtitle: Text(
            '${category.type.label} · ${category.section} · ${category.group.label}'
            '${category.fixed ? ' · Fixe' : ''}'
            '${category.archived ? ' · Archivée' : ''}'
            '${category.titheEligible ? ' · Éligible dîme' : ''}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const Icon(Icons.edit_outlined, size: 18),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _SecuritySettings extends ConsumerStatefulWidget {
  const _SecuritySettings();
  @override
  ConsumerState<_SecuritySettings> createState() => _SecuritySettingsState();
}

class _SecuritySettingsState extends ConsumerState<_SecuritySettings> {
  bool _biometricAvailable = false;
  List<BiometricType> _types = const [];

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final service = ref.read(biometricServiceProvider);
    final available = await service.isAvailable();
    final types = available
        ? await service.availableTypes()
        : const <BiometricType>[];
    if (mounted) {
      setState(() {
        _biometricAvailable = available;
        _types = types;
      });
    }
  }

  String get _biometricLabel {
    final face = _types.contains(BiometricType.face);
    final fingerprint = _types.contains(BiometricType.fingerprint);
    if (face && fingerprint) return 'empreinte ou visage';
    if (face) return 'visage';
    return 'empreinte';
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionControllerProvider).value;
    final palette = context.appColors;
    return SectionCard(
      title: 'Sécurité et session',
      subtitle: 'Verrouillage, biométrie et stockage local.',
      icon: Icons.shield_outlined,
      accent: const Color(0xFF24745E),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: session?.staySignedIn ?? true,
            onChanged: session == null
                ? null
                : (value) => ref
                      .read(sessionControllerProvider.notifier)
                      .setStaySignedIn(value),
            title: const Text('Rester connecté sur cet appareil'),
            subtitle: const Text(
              'Déverrouille automatiquement à la réouverture. Sinon, mot de passe après 10 min d’inactivité.',
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: session?.biometricEnabled ?? false,
            onChanged: !_biometricAvailable || session == null
                ? null
                : (value) => ref
                      .read(sessionControllerProvider.notifier)
                      .setBiometricEnabled(value),
            title: Text(
              _biometricAvailable
                  ? 'Déverrouiller avec l’$_biometricLabel'
                  : 'Déverrouillage biométrique indisponible',
            ),
            subtitle: Text(
              _biometricAvailable
                  ? 'Le mot de passe reste disponible en secours.'
                  : 'Ajoutez une empreinte ou un visage dans les réglages du système.',
            ),
          ),
          FutureBuilder<Directory>(
            future: ref.read(profileServiceProvider).directory,
            builder: (context, snapshot) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.folder_outlined),
              title: const Text('Dossier de stockage local'),
              subtitle: Text(
                snapshot.data?.path ?? 'Chargement du dossier de stockage…',
                style: TextStyle(fontSize: 11, color: palette.muted),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: session == null
                    ? null
                    : () async {
                        if (!await confirm(
                          context,
                          'Se déconnecter de cet appareil ?',
                          'La session enregistrée sera effacée. Vous devrez saisir votre mot de passe pour revenir. Vos données restent sur l’appareil.',
                        )) {
                          return;
                        }
                        await ref
                            .read(sessionControllerProvider.notifier)
                            .logout();
                      },
                icon: const Icon(Icons.logout),
                label: const Text('Se déconnecter'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
