import 'package:uuid/uuid.dart';

import '../models/finance_data.dart';

class ReferenceDataService {
  static String categoryId(String name) =>
      const Uuid().v5(Namespace.url.value, 'prinvesta/category/$name');

  static List<CategoryModel> categories() {
    final result = <CategoryModel>[];
    void add(
      String prefix,
      List<String> names,
      OperationType type,
      String section,
      BudgetGroup group, {
      bool essential = true,
      bool fixed = false,
      bool eligible = false,
    }) {
      for (final name in names) {
        final label = '$prefix · $name';
        result.add(
          CategoryModel(
            id: categoryId(label),
            name: label,
            type: type,
            section: section,
            group: group,
            essential: essential,
            fixed: fixed,
            titheEligible: eligible,
          ),
        );
      }
    }

    add(
      'Revenu',
      [
        'Salaire',
        'Honoraires',
        'Consultations',
        'Gardes',
        'Primes et indemnités',
        'Activité commerciale',
        'Bénéfices',
        'Loyers perçus',
        'Revenu occasionnel',
      ],
      OperationType.income,
      'Revenus',
      BudgetGroup.neutral,
      eligible: true,
    );
    add(
      'Revenu',
      ['Cadeau reçu', 'Remboursement de frais'],
      OperationType.income,
      'Revenus',
      BudgetGroup.neutral,
    );
    add(
      'Revenu',
      ['Autre entrée'],
      OperationType.income,
      'Revenus',
      BudgetGroup.neutral,
      eligible: true,
    );
    add(
      'Fixe',
      [
        'Loyer',
        'Eau',
        'Électricité',
        'Téléphone',
        'Internet',
        'Assurances',
        'Frais bancaires',
        'Transport régulier',
        'Personnel domestique',
        'Mensualités et contrats',
      ],
      OperationType.expense,
      'Charges fixes',
      BudgetGroup.needs,
      fixed: true,
    );
    add(
      'Fixe',
      ['Abonnements'],
      OperationType.expense,
      'Charges fixes',
      BudgetGroup.wants,
      fixed: true,
      essential: false,
    );
    add(
      'Quotidien',
      [
        'Alimentation et marché',
        'Courses',
        "Repas à l'extérieur",
        'Hygiène et ménage',
        'Habillement nécessaire',
        'Frais professionnels',
      ],
      OperationType.expense,
      'Vie quotidienne',
      BudgetGroup.needs,
    );
    add(
      'Mobilité',
      [
        'Essence',
        'Taxi et zémidjan',
        'Parking et péage',
        'Entretien véhicule',
        'Réparation véhicule',
      ],
      OperationType.expense,
      'Mobilité',
      BudgetGroup.needs,
    );
    add(
      'Santé',
      ['Consultations médicales', 'Médicaments', 'Analyses et soins'],
      OperationType.expense,
      'Santé',
      BudgetGroup.needs,
    );
    add(
      'Personnel',
      [
        'Beauté et coiffure',
        'Cosmétiques',
        'Sport et salle',
        'Shopping et vêtements',
      ],
      OperationType.expense,
      'Personnel',
      BudgetGroup.wants,
      essential: false,
    );
    add(
      'Loisirs',
      [
        'Restaurants et sorties',
        'Voyages et vacances',
        'Cadeaux offerts',
        'Divertissements',
        'Achats impulsifs',
      ],
      OperationType.expense,
      'Loisirs',
      BudgetGroup.wants,
      essential: false,
    );
    add(
      'Imprévu',
      ['Dépense exceptionnelle', 'Urgence'],
      OperationType.expense,
      'Imprévus',
      BudgetGroup.needs,
    );
    add(
      'Don',
      [
        'Dîme',
        'Offrandes',
        "Dons à l'Église",
        'Aide aux personnes vulnérables',
        'Œuvres caritatives',
        'Don exceptionnel',
      ],
      OperationType.donation,
      'Dîme et dons',
      BudgetGroup.donations,
    );
    add(
      'Famille',
      [
        'Papa',
        'Maman',
        'Frères et sœurs',
        'Autres membres',
        'Personnes à charge',
      ],
      OperationType.family,
      'Famille',
      BudgetGroup.needs,
    );
    add(
      'Épargne',
      [
        'Précaution',
        'Court et moyen terme',
        'Projets personnels',
        'Projets professionnels',
        'Immobilier',
        'Équipement',
        'Voyages',
        'Investissements',
        'Retraite',
      ],
      OperationType.savings,
      'Épargne',
      BudgetGroup.savings,
      fixed: true,
    );
    add(
      'Tontine',
      ['Cotisation'],
      OperationType.tontineContribution,
      'Tontines',
      BudgetGroup.savings,
      fixed: true,
    );
    add(
      'Tontine',
      ['Réception'],
      OperationType.tontineReceipt,
      'Tontines',
      BudgetGroup.neutral,
    );
    add(
      'Prêt',
      ['Argent prêté'],
      OperationType.loan,
      'Prêts accordés',
      BudgetGroup.neutral,
    );
    add(
      'Prêt',
      ['Remboursement reçu'],
      OperationType.loanRepayment,
      'Prêts accordés',
      BudgetGroup.neutral,
    );
    add(
      'Dette',
      ['Argent emprunté'],
      OperationType.borrowing,
      'Dettes',
      BudgetGroup.neutral,
    );
    add(
      'Dette',
      ['Remboursement versé'],
      OperationType.debtRepayment,
      'Dettes',
      BudgetGroup.needs,
      fixed: true,
    );
    add(
      'Compte',
      ['Transfert interne'],
      OperationType.transfer,
      'Comptes',
      BudgetGroup.neutral,
    );
    return result;
  }

  static FinanceData initial({
    required SettingsModel settings,
    required Map<String, int> balances,
    Map<String, Currency> currencies = const {},
    Map<String, String> banks = const {},
  }) {
    final previousDay = settings.startDate.subtract(const Duration(days: 1));
    return FinanceData(
      settings: settings,
      categories: categories(),
      accounts: [
        for (final entry in balances.entries)
          AccountModel(
            id: const Uuid().v4(),
            name: entry.key,
            openingBalance: entry.value,
            openingDate: previousDay,
            isSavings: entry.key == 'Épargne',
            currency: currencies[entry.key] ?? settings.defaultCurrency,
            bank:
                banks[entry.key] ??
                switch (entry.key) {
                  'Compte bancaire' => 'Banque principale',
                  'Espèces' => 'Espèces',
                  'Épargne' => 'Épargne interne',
                  _ => '',
                },
          ),
      ],
    );
  }
}
