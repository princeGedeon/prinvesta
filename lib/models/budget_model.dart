class BudgetModel {
  const BudgetModel({
    required this.categoryId,
    required this.month,
    required this.amount,
  });
  final String categoryId;
  final DateTime month;
  final int amount;
  String get id => '$categoryId:${month.year}-${month.month}';
  Map<String, dynamic> toJson() => {
    'categoryId': categoryId,
    'month': month.toIso8601String(),
    'amount': amount,
  };
  factory BudgetModel.fromJson(Map<String, dynamic> j) => BudgetModel(
    categoryId: j['categoryId'],
    month: DateTime.parse(j['month']),
    amount: j['amount'],
  );
}
