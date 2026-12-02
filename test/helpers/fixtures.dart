import 'package:prinvesta/models/finance_data.dart';
import 'package:prinvesta/services/reference_data_service.dart';

FinanceData fixture() => FinanceData(
  settings: SettingsModel(
    startDate: DateTime(2026, 1),
    titheRules: [TitheRule(from: DateTime(2026, 1), basisPoints: 1000)],
  ),
  accounts: [
    AccountModel(
      id: 'bank',
      name: 'Banque',
      openingDate: DateTime(2025, 12, 31),
      openingBalance: 500000,
    ),
    AccountModel(
      id: 'savings',
      name: 'Épargne',
      openingDate: DateTime(2025, 12, 31),
      isSavings: true,
    ),
  ],
  categories: ReferenceDataService.categories(),
);

String category(FinanceData data, OperationType type) =>
    data.categories.firstWhere((c) => c.type == type).id;
TransactionModel operation(
  FinanceData data,
  String id,
  OperationType type,
  int amount, {
  DateTime? date,
  String? commitmentId,
  String? destination,
}) => TransactionModel(
  id: id,
  date: date ?? DateTime(2026, 1, 10),
  categoryId: category(data, type),
  accountId: 'bank',
  amount: amount,
  commitmentId: commitmentId,
  destinationAccountId: destination,
);
