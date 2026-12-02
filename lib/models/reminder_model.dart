class ReminderModel {
  const ReminderModel({
    required this.id,
    required this.title,
    required this.detail,
    required this.dueDate,
    required this.route,
    this.amount,
    this.commitmentId,
    this.categoryId,
  });
  final String id, title, detail, route;
  final String? commitmentId, categoryId;
  final DateTime dueDate;
  final int? amount;
}
