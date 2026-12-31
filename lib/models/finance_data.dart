import 'account_model.dart';
import 'budget_model.dart';
import 'category_model.dart';
import 'commitment_model.dart';
import 'planned_operation_model.dart';
import 'review_model.dart';
import 'settings_model.dart';
import 'transaction_model.dart';
import 'document_model.dart';

export 'account_model.dart';
export 'budget_model.dart';
export 'category_model.dart';
export 'commitment_model.dart';
export 'enums.dart';
export 'planned_operation_model.dart';
export 'review_model.dart';
export 'settings_model.dart';
export 'transaction_model.dart';
export 'document_model.dart';
export 'organization_model.dart';

class FinanceData {
  FinanceData({
    required this.settings,
    List<AccountModel> accounts = const [],
    List<CategoryModel> categories = const [],
    List<TransactionModel> transactions = const [],
    List<BudgetModel> budgets = const [],
    List<CommitmentModel> commitments = const [],
    List<PlannedOperationModel> plannedOperations = const [],
    List<ReviewModel> reviews = const [],
    List<DocumentModel> documents = const [],
  }) : accounts = List.unmodifiable(accounts),
       categories = List.unmodifiable(categories),
       transactions = List.unmodifiable(transactions),
       budgets = List.unmodifiable(budgets),
       commitments = List.unmodifiable(commitments),
       plannedOperations = List.unmodifiable(plannedOperations),
       reviews = List.unmodifiable(reviews),
       documents = List.unmodifiable(documents);
  final SettingsModel settings;
  final List<AccountModel> accounts;
  final List<CategoryModel> categories;
  final List<TransactionModel> transactions;
  final List<BudgetModel> budgets;
  final List<CommitmentModel> commitments;
  final List<PlannedOperationModel> plannedOperations;
  final List<ReviewModel> reviews;
  final List<DocumentModel> documents;
  CategoryModel category(String id) => categories.firstWhere((e) => e.id == id);
  AccountModel account(String id) => accounts.firstWhere((e) => e.id == id);
  FinanceData copyWith({
    SettingsModel? settings,
    List<AccountModel>? accounts,
    List<CategoryModel>? categories,
    List<TransactionModel>? transactions,
    List<BudgetModel>? budgets,
    List<CommitmentModel>? commitments,
    List<PlannedOperationModel>? plannedOperations,
    List<ReviewModel>? reviews,
    List<DocumentModel>? documents,
  }) => FinanceData(
    settings: settings ?? this.settings,
    accounts: accounts ?? this.accounts,
    categories: categories ?? this.categories,
    transactions: transactions ?? this.transactions,
    budgets: budgets ?? this.budgets,
    commitments: commitments ?? this.commitments,
    plannedOperations: plannedOperations ?? this.plannedOperations,
    reviews: reviews ?? this.reviews,
    documents: documents ?? this.documents,
  );
  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'settings': settings.toJson(),
    'accounts': accounts.map((e) => e.toJson()).toList(),
    'categories': categories.map((e) => e.toJson()).toList(),
    'transactions': transactions.map((e) => e.toJson()).toList(),
    'budgets': budgets.map((e) => e.toJson()).toList(),
    'commitments': commitments.map((e) => e.toJson()).toList(),
    'plannedOperations': plannedOperations.map((e) => e.toJson()).toList(),
    'reviews': reviews.map((e) => e.toJson()).toList(),
    'documents': documents.map((e) => e.toJson()).toList(),
  };
  factory FinanceData.fromJson(Map<String, dynamic> j) {
    if (j['schemaVersion'] != 1) {
      throw const FormatException('Version de données non prise en charge.');
    }
    List<T> read<T>(String key, T Function(Map<String, dynamic>) parser) =>
        (j[key] as List)
            .map((e) => parser(Map<String, dynamic>.from(e)))
            .toList();
    return FinanceData(
      settings: SettingsModel.fromJson(
        Map<String, dynamic>.from(j['settings']),
      ),
      accounts: read('accounts', AccountModel.fromJson),
      categories: read('categories', CategoryModel.fromJson),
      transactions: read('transactions', TransactionModel.fromJson),
      budgets: read('budgets', BudgetModel.fromJson),
      commitments: read('commitments', CommitmentModel.fromJson),
      plannedOperations: j['plannedOperations'] == null
          ? const []
          : read('plannedOperations', PlannedOperationModel.fromJson),
      reviews: read('reviews', ReviewModel.fromJson),
      documents: j['documents'] == null
          ? const []
          : read('documents', DocumentModel.fromJson),
    );
  }
}
