import 'enums.dart';
import 'planned_operation_model.dart';
import 'organization_model.dart';

class TitheRule {
  const TitheRule({required this.from, required this.basisPoints});
  final DateTime from;

  /// 1000 points de base = 10 %, sans calcul monétaire en virgule flottante.
  final int basisPoints;
  Map<String, dynamic> toJson() => {
    'from': from.toIso8601String(),
    'basisPoints': basisPoints,
  };
  factory TitheRule.fromJson(Map<String, dynamic> j) =>
      TitheRule(from: DateTime.parse(j['from']), basisPoints: j['basisPoints']);
}

class SettingsModel {
  const SettingsModel({
    required this.startDate,
    this.titheRules = const [],
    this.openingDonationDue = 0,
    this.carryDonations = true,
    this.notificationsEnabled = false,
    this.notificationSound = true,
    this.notificationVibration = true,
    this.backgroundSyncEnabled = true,
    this.planningDefaultMode = PlanActionMode.manual,
    this.reminderDay = 5,
    this.reminderHour = 19,
    this.leadDays = 2,
    this.alertPercent = 80,
    this.dailyReminder = false,
    this.needsPercent = 50,
    this.wantsPercent = 20,
    this.savingsPercent = 20,
    this.donationsPercent = 10,
    this.eurRate = 655.957,
    this.usdRate = 600,
    this.defaultCurrency = Currency.eur,
    this.snoozedUntil = const {},
    this.organization = const OrganizationModel(),
  });
  final DateTime startDate;
  final List<TitheRule> titheRules;
  final int openingDonationDue,
      reminderDay,
      reminderHour,
      leadDays,
      alertPercent;
  final int needsPercent, wantsPercent, savingsPercent, donationsPercent;
  final bool carryDonations,
      notificationsEnabled,
      notificationSound,
      notificationVibration,
      backgroundSyncEnabled,
      dailyReminder;
  final PlanActionMode planningDefaultMode;

  /// Valeur en FCFA d'une unité de devise étrangère.
  final double eurRate, usdRate;

  /// Devise utilisée pour les nouveaux comptes et l'affichage des totaux.
  ///
  /// Les montants internes restent conservés dans l'unité de référence
  /// historique (FCFA) afin de ne pas réinterpréter les profils existants.
  final Currency defaultCurrency;
  final Map<String, String> snoozedUntil;
  final OrganizationModel organization;
  int rateAt(DateTime date) {
    var rate = 0;
    final rules = [...titheRules]..sort((a, b) => a.from.compareTo(b.from));
    for (final rule in rules) {
      if (!rule.from.isAfter(date)) rate = rule.basisPoints;
    }
    return rate;
  }

  Map<String, dynamic> toJson() => {
    'startDate': startDate.toIso8601String(),
    'titheRules': titheRules.map((e) => e.toJson()).toList(),
    'openingDonationDue': openingDonationDue,
    'carryDonations': carryDonations,
    'notificationsEnabled': notificationsEnabled,
    'notificationSound': notificationSound,
    'notificationVibration': notificationVibration,
    'backgroundSyncEnabled': backgroundSyncEnabled,
    'planningDefaultMode': planningDefaultMode.name,
    'reminderDay': reminderDay,
    'reminderHour': reminderHour,
    'leadDays': leadDays,
    'alertPercent': alertPercent,
    'dailyReminder': dailyReminder,
    'needsPercent': needsPercent,
    'wantsPercent': wantsPercent,
    'savingsPercent': savingsPercent,
    'donationsPercent': donationsPercent,
    'eurRate': eurRate,
    'usdRate': usdRate,
    'defaultCurrency': defaultCurrency.code,
    'snoozedUntil': snoozedUntil,
    'organization': organization.toJson(),
  };
  factory SettingsModel.fromJson(Map<String, dynamic> j) => SettingsModel(
    organization: OrganizationModel.fromJson(
      Map<String, dynamic>.from(j['organization'] as Map? ?? const {}),
    ),
    startDate: DateTime.parse(j['startDate']),
    titheRules: (j['titheRules'] as List)
        .map((e) => TitheRule.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    openingDonationDue: j['openingDonationDue'],
    carryDonations: j['carryDonations'],
    notificationsEnabled: j['notificationsEnabled'],
    notificationSound: j['notificationSound'] ?? true,
    notificationVibration: j['notificationVibration'] ?? true,
    backgroundSyncEnabled: j['backgroundSyncEnabled'] ?? true,
    planningDefaultMode: PlanActionMode.values.byName(
      j['planningDefaultMode'] ?? PlanActionMode.manual.name,
    ),
    reminderDay: j['reminderDay'],
    reminderHour: j['reminderHour'],
    leadDays: j['leadDays'],
    alertPercent: j['alertPercent'],
    dailyReminder: j['dailyReminder'],
    needsPercent: j['needsPercent'] ?? 50,
    wantsPercent: j['wantsPercent'] ?? 20,
    savingsPercent: j['savingsPercent'] ?? 20,
    donationsPercent: j['donationsPercent'] ?? 10,
    eurRate: (j['eurRate'] as num?)?.toDouble() ?? 655.957,
    usdRate: (j['usdRate'] as num?)?.toDouble() ?? 600,
    defaultCurrency: j['defaultCurrency'] == null
        ? Currency.eur
        : Currency.fromCode(j['defaultCurrency'] as String?),
    snoozedUntil: Map<String, String>.from(j['snoozedUntil'] ?? {}),
  );
}
