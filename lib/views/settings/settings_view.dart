import 'dart:io';

import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/app_theme.dart';
import '../../controllers/app_preferences_controller.dart';
import '../../controllers/finance_controller.dart';
import '../../controllers/reminder_controller.dart';
import '../../controllers/session_controller.dart';
import '../../models/app_preferences.dart';
import '../../models/finance_data.dart';
import '../widgets/page_widgets.dart';
import '../widgets/record_editor.dart';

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
          const PageHeading(
            'Paramètres',
            'Vos règles financières, vos rappels et votre référentiel de catégories.',
          ),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Apparence',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                Text(
                  'Thème : ${switch (preferences.themeMode) {
                    ThemeMode.system => 'Système',
                    ThemeMode.light => 'Clair',
                    ThemeMode.dark => 'Sombre',
                  }} · Navigation : ${preferences.navigationLayout.label}',
                ),
                Text(
                  preferences.simpleMode
                      ? 'Mode simple : les outils avancés restent dans Plus.'
                      : 'Mode avancé : tous les outils sont visibles.',
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: () => _appearance(context, ref, preferences),
                  child: const Text('Modifier l’apparence'),
                ),
              ],
            ),
          ),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dîme et dons',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                Text(
                  'Taux actuel : ${(settings.rateAt(DateTime.now()) / 100).toStringAsFixed(2)} % · Rappel le ${settings.reminderDay} du mois',
                ),
                Text(
                  settings.carryDonations
                      ? 'Les restes et avances sont reportés.'
                      : 'Les dons sont calculés séparément chaque mois.',
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: () => _donationRules(context, ref, data),
                  child: const Text('Modifier la règle de dons'),
                ),
              ],
            ),
          ),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rappels privés',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                Text(
                  settings.notificationsEnabled
                      ? 'Notifications système activées'
                      : 'Notifications système désactivées',
                ),
                Text(
                  'Heure préférée : ${settings.reminderHour.toString().padLeft(2, '0')}:00 · Préavis : ${settings.leadDays} jour(s)',
                ),
                Text(
                  'Planification par défaut : ${settings.planningDefaultMode.label} · Son : ${settings.notificationSound ? 'activé' : 'coupé'}',
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    OutlinedButton(
                      onPressed: () => _reminders(context, ref, data),
                      child: const Text('Configurer les rappels'),
                    ),
                    OutlinedButton(
                      onPressed: () => _planningSettings(context, ref, data),
                      child: const Text('Planification et son'),
                    ),
                    TextButton(
                      onPressed: () => perform(context, () async {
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
                      child: const Text('Tester une notification'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Android peut retarder les rappels selon ses réglages de batterie. macOS utilise les notifications système. Windows et Linux affichent les échéances dans l’application et le centre de rappels.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Devises et taux de change',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                Text(
                  'La devise principale est ${settings.defaultCurrency.label}. Elle est utilisée pour les totaux du tableau de bord et les nouveaux comptes. Chaque compte existant garde sa propre devise ; les montants sont convertis avec les taux ci-dessous.',
                ),
                const SizedBox(height: 6),
                Text(
                  '1 EUR = ${settings.eurRate.toStringAsFixed(3)} FCFA · 1 USD = ${settings.usdRate.toStringAsFixed(3)} FCFA',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    OutlinedButton(
                      onPressed: () => _currency(context, ref, data),
                      child: Text(
                        'Changer la devise principale (${settings.defaultCurrency.code})',
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => _rates(context, ref, data),
                      child: const Text('Ajuster les taux de change'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Répartition et alertes',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                Text(
                  'Besoins ${settings.needsPercent} % · Envies ${settings.wantsPercent} % · Épargne ${settings.savingsPercent} % · Dons ${settings.donationsPercent} %',
                ),
                Text('Alerte d’enveloppe à ${settings.alertPercent} %'),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: () => showRecordEditor(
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
                          SettingsModel.fromJson({...settings.toJson(), ...v}),
                        ),
                  ),
                  child: const Text('Ajuster les pourcentages'),
                ),
              ],
            ),
          ),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Catégories',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _category(context, ref),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Ajouter'),
                    ),
                  ],
                ),
                const Text(
                  'Renommer une catégorie ne casse pas les opérations liées. Le type d’une catégorie utilisée reste fixe.',
                  style: TextStyle(color: AppColors.muted),
                ),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    '${data.categories.length} catégories disponibles',
                  ),
                  children: [
                    for (final category in data.categories)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(category.name),
                        subtitle: Text(
                          '${category.type.label} · ${category.group.label}${category.archived ? ' · Archivée' : ''}${category.titheEligible ? ' · Éligible dîme' : ''}',
                        ),
                        trailing: const Icon(Icons.edit_outlined, size: 18),
                        onTap: () =>
                            _category(context, ref, existing: category),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const _SecuritySettings(),
          const InfoBanner(
            'Les profils ont des bases SQLite distinctes. Le contenu financier est chiffré par AES-256-GCM ; le nom du profil et les identifiants techniques restent visibles. Le chiffrement intégral du fichier SQLite n’est pas utilisé. Les exports XLSX, CSV et PDF sont en clair.',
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

  Future<void> _appearance(
    BuildContext context,
    WidgetRef ref,
    AppPreferences preferences,
  ) => showRecordEditor(
    context,
    title: 'Apparence et navigation',
    description: 'Choisissez le thème et la disposition du menu. Le mode simple garde les outils avancés dans Plus.',
    fields: [
      EditorField(
        'themeMode',
        'Thème',
        kind: FieldKind.choice,
        initial: preferences.themeMode.name,
        choices: const {
          'system': 'Système',
          'light': 'Clair',
          'dark': 'Sombre',
        },
      ),
      EditorField(
        'navigationLayout',
        'Disposition sur ordinateur',
        kind: FieldKind.choice,
        initial: preferences.navigationLayout.name,
        choices: {
          for (final layout in NavigationLayout.values)
            layout.name: layout.label,
        },
      ),
      EditorField(
        'simpleMode',
        'Mode simple',
        kind: FieldKind.toggle,
        initial: preferences.simpleMode,
      ),
    ],
    onSave: (v) async {
      final controller = ref.read(appPreferencesProvider.notifier);
      await controller.setThemeMode(ThemeMode.values.byName(v['themeMode']));
      await controller.setNavigationLayout(
        NavigationLayout.values.byName(v['navigationLayout']),
      );
      await controller.setSimpleMode(v['simpleMode'] == true);
    },
  );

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

  Future<void> _category(
    BuildContext context,
    WidgetRef ref, {
    CategoryModel? existing,
  }) {
    final data = ref.read(financeControllerProvider).requireValue!;
    final used =
        existing != null &&
        data.transactions.any((t) => t.categoryId == existing.id);
    return showRecordEditor(
      context,
      title: existing == null ? 'Nouvelle catégorie' : 'Modifier la catégorie',
      fields: [
        EditorField('name', 'Nom de la catégorie', initial: existing?.name),
        EditorField(
          'type',
          'Type',
          kind: FieldKind.choice,
          initial: existing?.type.name ?? OperationType.expense.name,
          choices: {
            for (final t in OperationType.values.where(
              (t) => !used || t == existing.type,
            ))
              t.name: t.label,
          },
        ),
        EditorField(
          'section',
          'Rubrique',
          initial: existing?.section ?? 'Personnel',
        ),
        EditorField(
          'group',
          'Groupe budgétaire',
          kind: FieldKind.choice,
          initial: existing?.group.name ?? BudgetGroup.needs.name,
          choices: {for (final g in BudgetGroup.values) g.name: g.label},
        ),
        EditorField(
          'essential',
          'Essentielle par défaut',
          kind: FieldKind.toggle,
          initial: existing?.essential ?? true,
        ),
        EditorField(
          'fixed',
          'Fixe par défaut',
          kind: FieldKind.toggle,
          initial: existing?.fixed ?? false,
        ),
        EditorField(
          'eligible',
          'Revenus éligibles à la dîme par défaut',
          kind: FieldKind.toggle,
          initial: existing?.titheEligible ?? false,
        ),
        EditorField(
          'archived',
          'Archiver (conserver l’historique)',
          kind: FieldKind.toggle,
          initial: existing?.archived ?? false,
        ),
      ],
      onSave: (v) => ref
          .read(financeControllerProvider.notifier)
          .saveCategory(
            CategoryModel(
              id: existing?.id ?? const Uuid().v4(),
              name: v['name'],
              type: OperationType.values.byName(v['type']),
              section: v['section'],
              group: BudgetGroup.values.byName(v['group']),
              essential: v['essential'],
              fixed: v['fixed'],
              titheEligible: v['eligible'],
              archived: v['archived'],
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
    return Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sécurité et session',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Le profil reste chiffré sur cet appareil. La session enregistrée permet de le retrouver après une fermeture, sans recréer de profil.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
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
              'À la réouverture, le profil se déverrouille automatiquement. Désactivez cette option pour exiger le mot de passe à chaque lancement et verrouiller après 10 minutes d’inactivité.',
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
                  ? 'Le mot de passe reste toujours disponible en secours.'
                  : 'Ajoutez une empreinte ou un visage dans les réglages du système, puis revenez ici.',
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
                style: const TextStyle(fontSize: 11),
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
