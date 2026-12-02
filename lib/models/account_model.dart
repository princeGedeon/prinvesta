import 'enums.dart';

class AccountModel {
  const AccountModel({
    required this.id,
    required this.name,
    required this.openingDate,
    this.openingBalance = 0,
    this.isSavings = false,
    this.bank = '',
    this.currency = Currency.xof,
  });
  final String id;
  final String name;
  final DateTime openingDate;
  final int openingBalance;
  final bool isSavings;

  /// Banque ou établissement associé (Société Générale, Boursorama, etc.).
  final String bank;

  /// Devise du compte. Le solde est conservé dans cette devise.
  final Currency currency;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'openingDate': openingDate.toIso8601String(),
    'openingBalance': openingBalance,
    'isSavings': isSavings,
    'bank': bank,
    'currency': currency.code,
  };
  factory AccountModel.fromJson(Map<String, dynamic> j) => AccountModel(
    id: j['id'],
    name: j['name'],
    openingDate: DateTime.parse(j['openingDate']),
    openingBalance: j['openingBalance'],
    isSavings: j['isSavings'],
    bank: j['bank'] ?? '',
    currency: Currency.fromCode(j['currency'] as String?),
  );
}
