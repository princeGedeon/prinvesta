/// Devises prises en charge par un compte.
///
/// Les montants sont stockés en unités mineures : le franc CFA n'a pas de
/// sous-unité, l'euro et le dollar sont stockés en centimes.
enum Currency {
  xof(
    code: 'XOF',
    label: 'FCFA',
    longName: 'Franc CFA',
    symbol: 'FCFA',
    decimals: 0,
  ),
  eur(code: 'EUR', label: 'Euro', longName: 'Euro', symbol: '€', decimals: 2),
  usd(
    code: 'USD',
    label: 'Dollar',
    longName: 'Dollar américain',
    symbol: r'$',
    decimals: 2,
  );

  const Currency({
    required this.code,
    required this.label,
    required this.longName,
    required this.symbol,
    required this.decimals,
  });

  final String code, label, longName, symbol;
  final int decimals;

  int get factor => decimals == 0 ? 1 : 100;

  static Currency fromCode(String? code) =>
      values.where((c) => c.code == code).firstOrNull ?? xof;

  String get description => '$label · $longName';
}

enum OperationType {
  income('Revenu'),
  expense('Dépense'),
  donation('Don'),
  family('Famille'),
  savings('Épargne'),
  tontineContribution('Tontine cotisation'),
  tontineReceipt('Tontine réception'),
  loan('Prêt accordé'),
  loanRepayment('Remboursement reçu'),
  borrowing('Emprunt reçu'),
  debtRepayment('Remboursement dette'),
  transfer('Transfert interne');

  const OperationType(this.label);
  final String label;
  bool get incoming =>
      const [income, tontineReceipt, loanRepayment, borrowing].contains(this);
  bool get needsCommitment => const [
    tontineContribution,
    tontineReceipt,
    loan,
    loanRepayment,
    borrowing,
    debtRepayment,
  ].contains(this);
  bool get consumption => this == expense || this == family;
}

enum BudgetGroup {
  needs('Besoins'),
  wants('Envies'),
  savings('Épargne'),
  donations('Dons'),
  neutral('Hors budget');

  const BudgetGroup(this.label);
  final String label;
}

enum CommitmentType {
  fixedCharge('Charges fixes'),
  savingsGoal('Épargne et projets'),
  tontine('Tontines'),
  loan('Prêts accordés'),
  debt('Dettes');

  const CommitmentType(this.label);
  final String label;
}

enum Frequency {
  daily('Quotidienne'),
  weekly('Hebdomadaire'),
  monthly('Mensuelle'),
  quarterly('Trimestrielle'),
  halfYearly('Semestrielle'),
  yearly('Annuelle'),
  once('Unique');

  const Frequency(this.label);
  final String label;
  int get monthStep => switch (this) {
    quarterly => 3,
    halfYearly => 6,
    yearly => 12,
    _ => 1,
  };
}
