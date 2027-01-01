import 'enums.dart';

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.type,
    required this.section,
    this.group = BudgetGroup.neutral,
    this.essential = true,
    this.fixed = false,
    this.titheEligible = false,
    this.archived = false,
    this.iconKey = '',
    this.colorValue,
  });
  final String id, name, section;
  final OperationType type;
  final BudgetGroup group;
  final bool essential, fixed, titheEligible, archived;

  /// Identité visuelle personnalisée. Vide ou nulle, elle est déduite du nom
  /// et de la rubrique pour conserver un rendu cohérent aux anciennes données.
  final String iconKey;
  final int? colorValue;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'section': section,
    'group': group.name,
    'essential': essential,
    'fixed': fixed,
    'titheEligible': titheEligible,
    'archived': archived,
    'iconKey': iconKey,
    'colorValue': colorValue,
  };
  factory CategoryModel.fromJson(Map<String, dynamic> j) => CategoryModel(
    id: j['id'],
    name: j['name'],
    type: OperationType.values.byName(j['type']),
    section: j['section'],
    group: BudgetGroup.values.byName(j['group']),
    essential: j['essential'],
    fixed: j['fixed'],
    titheEligible: j['titheEligible'],
    archived: j['archived'] ?? false,
    iconKey: j['iconKey'] as String? ?? '',
    colorValue: (j['colorValue'] as num?)?.toInt(),
  );
}
