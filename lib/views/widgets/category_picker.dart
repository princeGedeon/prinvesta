import 'package:material_ui/material_ui.dart';

import '../../models/finance_data.dart';
import 'category_visuals.dart';

/// Ouvre un sélecteur en deux temps : d'abord les rubriques, puis les
/// catégories de la rubrique choisie.
///
/// Les opérations courantes passent ainsi par une grille courte et colorée
/// au lieu d'une longue liste de toutes les catégories.
Future<CategoryModel?> showCategoryPicker(
  BuildContext context,
  FinanceData data, {
  OperationType? type,
  String title = 'Que voulez-vous ajouter ?',
}) {
  final categories = data.categories
      .where((c) => !c.archived && (type == null || c.type == type))
      .toList();
  if (categories.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Aucune catégorie disponible.')),
    );
    return Future.value(null);
  }
  return showModalBottomSheet<CategoryModel>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => _CategoryPickerSheet(categories: categories, title: title),
  );
}

class _CategoryPickerSheet extends StatefulWidget {
  const _CategoryPickerSheet({required this.categories, required this.title});

  final List<CategoryModel> categories;
  final String title;

  @override
  State<_CategoryPickerSheet> createState() => _CategoryPickerSheetState();
}

class _CategoryPickerSheetState extends State<_CategoryPickerSheet> {
  String? _section;

  @override
  Widget build(BuildContext context) {
    final sections = <String, List<CategoryModel>>{};
    for (final category in widget.categories) {
      sections.putIfAbsent(category.section, () => []).add(category);
    }
    final current = _section == null ? null : sections[_section];
    // Une seule rubrique : on montre directement ses catégories.
    final active =
        current ?? (sections.length == 1 ? sections.values.single : null);
    final activeSection = current == null && sections.length == 1
        ? sections.keys.single
        : _section;
    final width = MediaQuery.sizeOf(context).width;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.84,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (_section != null)
                    IconButton(
                      onPressed: () => setState(() => _section = null),
                      icon: const Icon(Icons.arrow_back),
                      tooltip: 'Retour aux rubriques',
                    ),
                  Expanded(
                    child: Text(
                      activeSection ?? widget.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              if (activeSection != null)
                Text(
                  '${active!.length} catégorie${active.length > 1 ? 's' : ''} · choisissez celle qui correspond',
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: active == null
                      ? _sectionGrid(sections, width)
                      : _categoryGrid(active, width),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionGrid(
    Map<String, List<CategoryModel>> sections,
    double width,
  ) => GridView.count(
    crossAxisCount: width < 430 ? 2 : 3,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    mainAxisSpacing: 10,
    crossAxisSpacing: 10,
    childAspectRatio: 1.22,
    children: [
      for (final entry in sections.entries)
        _PickerTile(
          visual: categoryVisual(entry.value.first),
          title: entry.key,
          subtitle:
              '${entry.value.length} catégorie${entry.value.length > 1 ? 's' : ''}',
          onTap: () => setState(() => _section = entry.key),
        ),
    ],
  );

  Widget _categoryGrid(List<CategoryModel> categories, double width) =>
      GridView.count(
        crossAxisCount: width < 430 ? 2 : 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.28,
        children: [
          for (final category in categories)
            _PickerTile(
              visual: categoryVisual(category),
              title: _shortName(category.name),
              subtitle: category.type.label,
              onTap: () => Navigator.pop(context, category),
            ),
        ],
      );

  String _shortName(String name) =>
      name.contains(' · ') ? name.split(' · ').last : name;
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.visual,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final CategoryVisual visual;
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: visual.color.withValues(alpha: 0.06),
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: visual.color.withValues(alpha: 0.16)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: visual.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(visual.icon, size: 19, color: visual.color),
            ),
            const Spacer(),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: visual.color.withValues(alpha: 0.85),
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
