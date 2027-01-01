import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../models/finance_data.dart';
import '../widgets/category_visuals.dart';
import '../widgets/responsive_editor_dialog.dart';
import '../widgets/sensitive_action_dialog.dart';
import 'appearance_dialog.dart';

String categoryDefaultSection(
  ProfileKind kind,
  OperationType type,
  bool fixed,
) {
  if (kind == ProfileKind.business) {
    return switch (type) {
      OperationType.income => 'Recettes de l’entreprise',
      OperationType.expense => 'Fonctionnement',
      OperationType.savings => 'Réserves et projets',
      OperationType.loan || OperationType.loanRepayment => 'Avances et prêts',
      OperationType.borrowing ||
      OperationType.debtRepayment => 'Dettes et emprunts',
      OperationType.transfer => 'Transferts internes',
      _ => type.label,
    };
  }
  return switch (type) {
    OperationType.income => 'Revenus',
    OperationType.expense => fixed ? 'Charges fixes' : 'Vie quotidienne',
    OperationType.donation => 'Dîme et dons',
    OperationType.family => 'Famille',
    OperationType.savings => 'Épargne',
    OperationType.loan || OperationType.loanRepayment => 'Prêts accordés',
    OperationType.borrowing || OperationType.debtRepayment => 'Dettes',
    OperationType.transfer => 'Transferts internes',
    _ => type.label,
  };
}

Future<void> showCategoryEditor(
  BuildContext context, {
  required FinanceData data,
  required Future<void> Function(CategoryModel category) onSave,
  CategoryModel? existing,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) =>
      _CategoryEditorDialog(data: data, existing: existing, onSave: onSave),
);

class _CategoryEditorDialog extends StatefulWidget {
  const _CategoryEditorDialog({
    required this.data,
    required this.onSave,
    this.existing,
  });

  final FinanceData data;
  final CategoryModel? existing;
  final Future<void> Function(CategoryModel category) onSave;

  @override
  State<_CategoryEditorDialog> createState() => _CategoryEditorDialogState();
}

class _CategoryEditorDialogState extends State<_CategoryEditorDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _section;
  late OperationType _type;
  late BudgetGroup _group;
  late bool _essential, _fixed, _eligible, _archived;
  late String _iconKey;
  int? _colorValue;
  bool _busy = false;
  String? _error;

  ProfileKind get _kind => widget.data.settings.organization.kind;
  bool get _professional => _kind == ProfileKind.business;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _type = existing?.type ?? OperationType.expense;
    _fixed = existing?.fixed ?? false;
    _name = TextEditingController(text: existing?.name ?? '');
    _section = TextEditingController(
      text: existing?.section ?? categoryDefaultSection(_kind, _type, _fixed),
    );
    _group = existing?.group ?? BudgetGroup.needs;
    _essential = existing?.essential ?? true;
    _eligible = existing?.titheEligible ?? false;
    _archived = existing?.archived ?? false;
    _iconKey = existing?.iconKey ?? '';
    _colorValue = existing?.colorValue;
  }

  @override
  void dispose() {
    _name.dispose();
    _section.dispose();
    super.dispose();
  }

  CategoryModel get _preview => CategoryModel(
    id: widget.existing?.id ?? 'preview',
    name: _name.text.trim().isEmpty ? 'Catégorie' : _name.text.trim(),
    type: _type,
    section: _section.text.trim(),
    group: _group,
    essential: _essential,
    fixed: _fixed,
    titheEligible: _eligible,
    archived: _archived,
    iconKey: _iconKey,
    colorValue: _colorValue,
  );

  Set<OperationType> get _usedTypes {
    final existing = widget.existing;
    if (existing == null) return const {};
    final data = widget.data;
    final used = <OperationType>{};
    bool references(String categoryId) => categoryId == existing.id;
    if (data.transactions.any((t) => references(t.categoryId)) ||
        data.budgets.any((b) => references(b.categoryId)) ||
        data.plannedOperations.any((p) => references(p.categoryId)) ||
        data.commitments.any((c) => references(c.categoryId)) ||
        data.documents.any((d) => d.ownerId == existing.id)) {
      used.add(existing.type);
    }
    return used;
  }

  List<String> _suggestions() {
    final sections = <String>[
      categoryDefaultSection(_kind, _type, _fixed),
      categoryDefaultSection(_kind, _type, !_fixed),
      for (final category in widget.data.categories.where(
        (c) => c.type == _type && !c.archived,
      ))
        category.section,
    ];
    final unique = <String>[];
    for (final section in sections) {
      final trimmed = section.trim();
      if (trimmed.isNotEmpty && !unique.contains(trimmed)) {
        unique.add(trimmed);
      }
    }
    return unique;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final existing = widget.existing;
    if (existing != null && !existing.archived && _archived) {
      final confirmed = await confirmSensitiveAction(
        context,
        'Archiver cette catégorie ?',
        'La catégorie ne sera plus proposée pour les nouvelles opérations. L’historique et les écritures existantes sont conservés. Vous pourrez la réactiver dans Paramètres.',
        phrase: 'ARCHIVER',
      );
      if (!confirmed || !mounted) return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(
        CategoryModel(
          id: existing?.id ?? const Uuid().v4(),
          name: _name.text.trim(),
          type: _type,
          section: _section.text.trim(),
          group: _group,
          essential: _essential,
          fixed: _fixed,
          titheEligible: _professional
              ? existing?.titheEligible ?? false
              : _eligible,
          archived: _archived,
          iconKey: _iconKey,
          colorValue: _colorValue,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error.toString().replaceFirst('FormatException: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    final used = _usedTypes;
    final suggested = _suggestions();
    final visual = categoryVisual(_preview);
    return PopScope(
      canPop: !_busy,
      child: ResponsiveEditorDialog(
        maxWidth: 720,
        title: widget.existing == null
            ? _professional
                  ? 'Nouvelle catégorie entreprise'
                  : 'Nouvelle catégorie personnelle'
            : 'Modifier la catégorie',
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Enregistrement…' : 'Enregistrer'),
          ),
        ],
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: visual.color.withValues(alpha: .07),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: visual.color.withValues(alpha: .22),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: visual.color.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(visual.icon, color: visual.color, size: 25),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _preview.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_type.label} · ${_section.text.trim().isEmpty ? 'Sans rubrique' : _section.text.trim()}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              TextFormField(
                controller: _name,
                enabled: !_busy,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nom de la catégorie',
                ),
                onChanged: (_) => setState(() {}),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Indiquez un nom.'
                    : widget.data.categories.any(
                        (c) =>
                            c.id != widget.existing?.id &&
                            c.name.trim().toLowerCase() ==
                                value.trim().toLowerCase(),
                      )
                    ? 'Cette catégorie existe déjà.'
                    : null,
              ),
              ResponsiveFieldGrid(
                children: [
                  DropdownButtonFormField<OperationType>(
                    initialValue: _type,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Fonction',
                      helperText: 'Nature de l’opération associée.',
                    ),
                    items: [
                      for (final type in OperationType.values)
                        DropdownMenuItem(
                          value: type,
                          enabled:
                              used.isEmpty ||
                              used.contains(type) ||
                              !used.contains(_type) ||
                              type == _type,
                          child: Text(
                            type.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: _busy
                        ? null
                        : (value) {
                            if (value == null) return;
                            if (used.contains(_type) && value != _type) return;
                            final previousDefault = categoryDefaultSection(
                              _kind,
                              _type,
                              _fixed,
                            );
                            setState(() {
                              _type = value;
                              final current = _section.text.trim();
                              if (current.isEmpty ||
                                  current == previousDefault ||
                                  suggested.contains(current)) {
                                _section.text = categoryDefaultSection(
                                  _kind,
                                  _type,
                                  _fixed,
                                );
                              }
                            });
                          },
                  ),
                  TextFormField(
                    controller: _section,
                    enabled: !_busy,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Rubrique',
                      helperText: 'Regroupement affiché dans le sélecteur.',
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Indiquez une rubrique.'
                        : null,
                  ),
                ],
              ),
              if (used.isNotEmpty)
                Text(
                  'La fonction d’une catégorie déjà utilisée reste fixe pour protéger l’historique.',
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final section in suggested.take(6))
                    ActionChip(
                      label: Text(section),
                      onPressed: _busy
                          ? null
                          : () => setState(() => _section.text = section),
                    ),
                ],
              ),
              DropdownButtonFormField<BudgetGroup>(
                initialValue: _group,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Groupe budgétaire',
                  helperText: 'Repère de répartition, sans bloquer d’argent.',
                ),
                items: [
                  for (final group in BudgetGroup.values)
                    DropdownMenuItem(
                      value: group,
                      child: Text(group.label, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _group = value ?? _group),
              ),
              Text('Icône', style: Theme.of(context).textTheme.titleSmall),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _IconChoice(
                    selected: _iconKey.isEmpty,
                    icon: visual.icon,
                    color: visual.color,
                    tooltip: 'Icône automatique',
                    onTap: () => setState(() => _iconKey = ''),
                  ),
                  for (final option in categoryIconOptions)
                    _IconChoice(
                      selected: _iconKey == option.key,
                      icon: option.icon,
                      color: visual.color,
                      tooltip: option.label,
                      onTap: () => setState(() => _iconKey = option.key),
                    ),
                ],
              ),
              Text('Couleur', style: Theme.of(context).textTheme.titleSmall),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('Auto'),
                    selected: _colorValue == null,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _colorValue = null),
                  ),
                  for (final value in categoryColorChoices)
                    InkWell(
                      onTap: _busy
                          ? null
                          : () => setState(() => _colorValue = value),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Color(value),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _colorValue == value
                                ? palette.onSurface
                                : palette.outlineVariant,
                            width: _colorValue == value ? 3 : 1,
                          ),
                        ),
                        child: _colorValue == value
                            ? const Icon(
                                Icons.check,
                                size: 17,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Couleur personnalisée',
                    onPressed: _busy
                        ? null
                        : () async {
                            final color = await showPrinvestaColorPicker(
                              context,
                              title: 'Couleur de la catégorie',
                              initial: visual.color,
                            );
                            if (color != null) {
                              setState(() => _colorValue = color.toARGB32());
                            }
                          },
                    icon: const Icon(Icons.colorize_outlined),
                  ),
                ],
              ),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  _EditorSwitch(
                    label: 'Essentielle',
                    value: _essential,
                    onChanged: _busy
                        ? null
                        : (value) => setState(() => _essential = value),
                  ),
                  _EditorSwitch(
                    label: 'Fixe / récurrente',
                    value: _fixed,
                    onChanged: _busy
                        ? null
                        : (value) => setState(() {
                            final previousDefault = categoryDefaultSection(
                              _kind,
                              _type,
                              _fixed,
                            );
                            _fixed = value;
                            if (_section.text.trim().isEmpty ||
                                _section.text.trim() == previousDefault) {
                              _section.text = categoryDefaultSection(
                                _kind,
                                _type,
                                _fixed,
                              );
                            }
                          }),
                  ),
                  if (!_professional)
                    _EditorSwitch(
                      label: 'Éligible à la dîme',
                      value: _eligible,
                      onChanged: _busy
                          ? null
                          : (value) => setState(() => _eligible = value),
                    ),
                  if (widget.existing != null)
                    _EditorSwitch(
                      label: 'Archivée',
                      value: _archived,
                      onChanged: _busy
                          ? null
                          : (value) => setState(() => _archived = value),
                    ),
                ],
              ),
              if (_error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.errorContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(color: palette.onErrorContainer),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.selected,
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: .16)
                : palette.surfaceContainerLow,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? color : palette.outlineVariant,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Icon(
            icon,
            size: 19,
            color: selected ? color : palette.onSurface,
          ),
        ),
      ),
    );
  }
}

class _EditorSwitch extends StatelessWidget {
  const _EditorSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(label),
    selected: value,
    onSelected: onChanged == null ? null : (selected) => onChanged!(selected),
  );
}
