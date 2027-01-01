import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/app_theme.dart';
import '../../controllers/finance_controller.dart';
import '../../core/formatters.dart';
import '../../models/finance_data.dart';
import '../../services/finance_service.dart';
import '../widgets/category_visuals.dart';
import '../widgets/page_widgets.dart';
import '../widgets/record_editor.dart';
import '../widgets/sensitive_action_dialog.dart';

class PlanningView extends ConsumerWidget {
  const PlanningView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef _) => FinanceBody(
    builder: (context, ref, data, month) {
      final service = ref.read(financeServiceProvider);
      final occurrences = service.plannedInMonth(data, month);
      final income = service.plannedIncome(data, month);
      final expense = service.plannedExpense(data, month);
      final activePlans = data.plannedOperations.toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      return PageContent(
        children: [
          PageHeading(
            'Planification',
            'Pour une dépense ou une recette à venir : fixez la date, le montant et le compte, puis choisissez manuel, automatique ou notification. Une dépense déjà payée se note dans Journal.',
            action: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _sync(context, ref),
                  icon: const Icon(Icons.sync),
                  label: const Text('Synchroniser'),
                ),
                FilledButton.icon(
                  onPressed: () => _edit(context, ref, data),
                  icon: const Icon(Icons.add),
                  label: const Text('Nouvelle planification'),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              Metric(
                'Revenus planifiés',
                moneyBase(data, income),
                color: AppColors.green,
              ),
              Metric(
                'Paiements planifiés',
                moneyBase(data, expense),
                color: AppColors.amber,
              ),
              Metric(
                'Solde projeté du mois',
                moneyBase(data, income - expense),
                color: income - expense < 0
                    ? context.appColors.danger
                    : context.appColors.primary,
                detail: 'Hors opérations déjà réalisées',
              ),
            ],
          ),
          const InfoBanner(
            'Manuel : confirmez avec « Comptabiliser ». Automatique : les échéances dues sont ajoutées au journal à l’ouverture, ou en arrière-plan sur Android si activé. Notification seulement : aucun ajout automatique. Aucun de ces modes ne déclenche un paiement bancaire. Une récurrence mensuelle crée une nouvelle échéance chaque mois, sans doublon.',
          ),
          const InfoBanner(
            'Notifications : activez-les dans Paramètres → Rappels privés. Android et macOS peuvent avertir lorsque l’application est fermée, sous réserve des autorisations système. Sur Windows et Linux, consultez l’application. Il n’y a pas de relance quotidienne automatique jusqu’au règlement ; une échéance non traitée reste à confirmer dans son mois de planification.',
          ),
          if (occurrences.isEmpty)
            EmptyState(
              'Aucune échéance planifiée pour ${monthLabel(month)}',
              'Ajoutez un revenu fixe, un paiement ou un projet. Vous pourrez le confirmer le moment venu.',
              icon: Icons.event_note_outlined,
              action: FilledButton.icon(
                onPressed: () => _edit(context, ref, data),
                icon: const Icon(Icons.add),
                label: const Text('Planifier quelque chose'),
              ),
            )
          else
            Surface(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final occurrence in occurrences)
                    _OccurrenceTile(
                      data: data,
                      occurrence: occurrence,
                      onConfirm: () =>
                          _confirmOccurrence(context, ref, data, occurrence),
                      onEdit: () =>
                          _edit(context, ref, data, plan: occurrence.plan),
                      onDelete: () => _delete(context, ref, occurrence.plan),
                    ),
                ],
              ),
            ),
          if (activePlans.isNotEmpty) ...[
            Text(
              'Planifications enregistrées',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Surface(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final plan in activePlans)
                    ListTile(
                      leading: _CategoryDot(
                        category: data.category(plan.categoryId),
                      ),
                      title: Text(data.category(plan.categoryId).name),
                      subtitle: Text(
                        '${plan.active ? 'Active' : 'Désactivée'} · ${plan.recurrence.label} · ${plan.actionMode.label} · début ${shortDate(plan.date)}'
                        '${plan.endDate == null ? '' : ' · fin ${shortDate(plan.endDate!)}'}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            moneyBase(data, plan.amount),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Gérer ce projet',
                            onSelected: (value) {
                              if (value == 'edit') {
                                _edit(context, ref, data, plan: plan);
                              } else if (value == 'delete') {
                                _delete(context, ref, plan);
                              } else if (value == 'toggle') {
                                _toggleActive(context, ref, plan);
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Modifier'),
                              ),
                              PopupMenuItem(
                                value: 'toggle',
                                child: Text(
                                  plan.active ? 'Désactiver' : 'Réactiver',
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Supprimer'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      );
    },
  );

  Future<void> _sync(BuildContext context, WidgetRef ref) async {
    await perform(context, () async {
      final posted = await ref
          .read(financeControllerProvider.notifier)
          .syncPlannedOperations();
      if (posted == 0) {
        throw const FormatException(
          'Aucune nouvelle échéance automatique à comptabiliser.',
        );
      }
    }, success: 'Échéances automatiques comptabilisées.');
  }

  Future<void> _toggleActive(
    BuildContext context,
    WidgetRef ref,
    PlannedOperationModel plan,
  ) async {
    final confirmed = await confirmSensitiveAction(
      context,
      plan.active
          ? 'Désactiver cette planification ?'
          : 'Réactiver cette planification ?',
      plan.active
          ? 'Les prochaines échéances, notifications et écritures automatiques seront arrêtées. Le journal existant sera conservé. La planification restera visible et pourra être réactivée.'
          : 'La planification reprendra. En mode automatique, les échéances en retard pourront être comptabilisées lors de la synchronisation, sans doublon.',
      phrase: plan.active ? 'DESACTIVER' : 'REACTIVER',
    );
    if (!confirmed || !context.mounted) return;
    await perform(
      context,
      () => ref
          .read(financeControllerProvider.notifier)
          .setPlannedOperationActive(plan.id, !plan.active),
    );
  }

  Future<void> _confirmOccurrence(
    BuildContext context,
    WidgetRef ref,
    FinanceData data,
    PlannedOccurrence occurrence,
  ) async {
    final category = data.category(occurrence.plan.categoryId);
    final account = data.account(occurrence.plan.accountId);
    if (!await confirm(
      context,
      'Comptabiliser cette échéance ?',
      '${moneyBase(data, occurrence.plan.amount)} seront ajoutés au journal le ${shortDate(occurrence.date)} depuis ${account.name} (${category.name}).',
    )) {
      return;
    }
    if (!context.mounted) return;
    await perform(
      context,
      () => ref
          .read(financeControllerProvider.notifier)
          .confirmPlannedOccurrence(occurrence.plan, occurrence.date),
      success: 'Opération ajoutée au journal.',
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    PlannedOperationModel plan,
  ) async {
    if (!await confirmSensitiveAction(
      context,
      'Supprimer cette planification ?',
      'Les opérations déjà comptabilisées restent dans le journal.',
    )) {
      return;
    }
    if (!context.mounted) return;
    await perform(
      context,
      () => ref
          .read(financeControllerProvider.notifier)
          .deletePlannedOperation(plan.id),
      success: 'Planification supprimée.',
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    FinanceData data, {
    PlannedOperationModel? plan,
  }) {
    final categories = data.categories
        .where(
          (c) =>
              !c.archived &&
              [
                OperationType.income,
                OperationType.expense,
                OperationType.donation,
                OperationType.family,
              ].contains(c.type),
        )
        .toList();
    if (categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucune catégorie planifiable.')),
      );
      return Future.value();
    }
    final accounts = data.accounts;
    if (accounts.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Créez d’abord un compte.')));
      return Future.value();
    }
    final defaultAccount = accounts.firstWhere(
      (a) => !a.isSavings,
      orElse: () => accounts.first,
    );
    final initialCategory =
        plan?.categoryId ??
        categories
            .firstWhere(
              (c) => c.type == OperationType.expense,
              orElse: () => categories.first,
            )
            .id;
    final currency = data.settings.defaultCurrency;
    return showRecordEditor(
      context,
      title: plan == null
          ? 'Nouvelle planification'
          : 'Modifier la planification',
      description: 'Ces montants sont seulement prévus. Ils ne modifient ni le solde ni les opérations tant que vous ne confirmez pas l’échéance.',
      fields: [
        EditorField(
          'category',
          'Catégorie',
          kind: FieldKind.choice,
          initial: initialCategory,
          choices: {for (final c in categories) c.id: c.name},
        ),
        EditorField(
          'account',
          'Compte prévu',
          kind: FieldKind.choice,
          initial: plan?.accountId ?? defaultAccount.id,
          choices: {
            for (final a in accounts) a.id: '${a.name} · ${a.currency.code}',
          },
        ),
        EditorField(
          'amount',
          'Montant prévu en ${currency.label}',
          kind: FieldKind.money,
          initial: const FinanceService().baseToDisplay(
            data,
            plan?.amount ?? 0,
          ),
          currency: currency,
        ),
        EditorField(
          'date',
          'Date de l’échéance',
          kind: FieldKind.date,
          initial: plan?.date ?? DateTime.now(),
          help: 'Pour une planification mensuelle, le jour de cette date sera conservé chaque mois.',
        ),
        EditorField(
          'recurrence',
          'Répétition',
          kind: FieldKind.choice,
          initial: (plan?.recurrence ?? PlanRecurrence.once).name,
          choices: {for (final r in PlanRecurrence.values) r.name: r.label},
        ),
        EditorField(
          'end',
          'Fin de la répétition (facultatif)',
          kind: FieldKind.date,
          required: false,
          initial: plan?.endDate,
        ),
        EditorField(
          'actionMode',
          'Traitement de l’échéance',
          kind: FieldKind.choice,
          initial: (plan?.actionMode ?? data.settings.planningDefaultMode).name,
          choices: {
            for (final mode in PlanActionMode.values) mode.name: mode.label,
          },
          help: 'Manuel : vous confirmez. Automatique : l’opération est créée à l’échéance. Notification seulement : aucune écriture automatique.',
        ),
        EditorField(
          'note',
          'Note / objet',
          kind: FieldKind.multiline,
          required: false,
          initial: plan?.note,
        ),
        EditorField(
          'active',
          'Planification active',
          kind: FieldKind.toggle,
          initial: plan?.active ?? true,
        ),
      ],
      onSave: (v) async {
        if (plan?.active == true &&
            v['active'] == false &&
            !await confirmSensitiveAction(
              context,
              'Désactiver cette planification ?',
              'Les prochaines échéances, notifications et écritures automatiques de cette planification seront arrêtées. Les opérations déjà présentes dans le journal seront conservées.',
              phrase: 'DESACTIVER',
            )) {
          return;
        }
        final date = v['date'] as DateTime;
        final end = v['end'] as DateTime?;
        if (end != null && end.isBefore(date)) {
          throw const FormatException(
            'La date de fin doit être postérieure à l’échéance.',
          );
        }
        final amount = v['amount'] as int;
        if (amount <= 0) {
          throw const FormatException('Le montant doit être supérieur à zéro.');
        }
        await ref
            .read(financeControllerProvider.notifier)
            .savePlannedOperation(
              PlannedOperationModel(
                id: plan?.id ?? const Uuid().v4(),
                categoryId: v['category'],
                accountId: v['account'],
                amount: const FinanceService().displayToBase(data, amount),
                date: date,
                recurrence: PlanRecurrence.values.byName(v['recurrence']),
                endDate: end,
                note: v['note'] ?? '',
                active: v['active'] ?? true,
                actionMode: PlanActionMode.values.byName(v['actionMode']),
                confirmedKeys: plan?.confirmedKeys ?? const {},
              ),
            );
      },
    );
  }
}

class _OccurrenceTile extends StatelessWidget {
  const _OccurrenceTile({
    required this.data,
    required this.occurrence,
    required this.onConfirm,
    required this.onEdit,
    required this.onDelete,
  });

  final FinanceData data;
  final PlannedOccurrence occurrence;
  final VoidCallback onConfirm, onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    final plan = occurrence.plan;
    final category = data.category(plan.categoryId);
    final income = category.type.incoming;
    return ListTile(
      leading: _CategoryDot(category: category),
      title: Text(category.name),
      subtitle: Text(
        '${shortDate(occurrence.date)} · ${data.account(plan.accountId).name}'
        '${plan.recurrence == PlanRecurrence.monthly ? ' · chaque mois' : ''}'
        ' · ${plan.actionMode.label}',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            moneyBase(data, plan.amount),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: income
                  ? AppColors.green
                  : Theme.of(context).colorScheme.onSurface,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Actions',
            onSelected: (value) {
              switch (value) {
                case 'confirm':
                  onConfirm();
                case 'edit':
                  onEdit();
                case 'delete':
                  onDelete();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'confirm',
                child: Text('Comptabiliser maintenant'),
              ),
              PopupMenuItem(value: 'edit', child: Text('Modifier')),
              PopupMenuItem(value: 'delete', child: Text('Supprimer')),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryDot extends StatelessWidget {
  const _CategoryDot({required this.category});
  final CategoryModel category;

  @override
  Widget build(BuildContext context) {
    final visual = categoryVisual(category);
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: visual.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(visual.icon, size: 20, color: visual.color),
    );
  }
}
