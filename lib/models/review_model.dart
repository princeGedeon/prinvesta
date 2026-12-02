class ReviewModel {
  const ReviewModel({
    required this.month,
    this.rating = 5,
    this.positive = '',
    this.regrets = '',
    this.actions = '',
  });
  final DateTime month;
  final int rating;
  final String positive, regrets, actions;
  String get id => '${month.year}-${month.month}';
  Map<String, dynamic> toJson() => {
    'month': month.toIso8601String(),
    'rating': rating,
    'positive': positive,
    'regrets': regrets,
    'actions': actions,
  };
  factory ReviewModel.fromJson(Map<String, dynamic> j) => ReviewModel(
    month: DateTime.parse(j['month']),
    rating: j['rating'],
    positive: j['positive'],
    regrets: j['regrets'],
    actions: j['actions'],
  );
}
