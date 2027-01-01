import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/app_theme.dart';
import '../../controllers/finance_controller.dart';
import '../../core/formatters.dart';
import '../../models/finance_data.dart';
import '../../services/finance_service.dart';
import '../transactions/transaction_editor.dart';
import '../widgets/page_widgets.dart';
import '../widgets/sensitive_action_dialog.dart';
import '../widgets/record_editor.dart';

class CommitmentsView extends ConsumerWidget {
  const CommitmentsView({required this.type, super.key});
  final CommitmentType type;
  String get description => switch (type) {
    CommitmentType.fixedCharge => 'Suivez un engagement régulier (loyer, abonnement, assurance) et ses paiements associés. Chaque paiement réel se note dans Journal en liant sa fiche.',
    CommitmentType.savingsGoal =>
      'Une destination, un montant et une date pour votre épargne.',
    CommitmentType.tontine => 'Vos cycles, cotisations et réceptions. Une réception n’est pas un revenu ordinaire.',
    CommitmentType.loan => 'L’argent à récupérer. Chaque prêt peut avoir sa propre fiche, même pour une même personne.',
    CommitmentType.debt =>
      'L’argent à rembourser, vos mensualités et leurs échéances.',
  };
  @override
  Widget build(BuildContext context, WidgetRef ref) => FinanceBody(
    builder: (context, ref, data, month) {
      final rows = data.commitments.where((e) => e.type == type).toList();
      final service = ref.read(financeServiceProvider),
          through = service.endOfMonth(month);
      final remaining = rows.fold(
        0,
        (s, c) => s + service.remaining(data, c, month),
      );
      final balance = rows.fold(
        0,
        (s, c) => s + service.outstanding(data, c, through),
      );
      return PageContent(
        children: [
          PageHeading(
            data.settings.organization.professional
                ? switch (type) {
                    CommitmentType.fixedCharge => 'Charges récurrentes',
                    CommitmentType.savingsGoal => 'Réserves et projets',
                    CommitmentType.debt => 'Dettes et emprunts',
                    CommitmentType.loan => 'Avances et prêts accordés',
                    _ => type.label,
                  }
                : type.label,
            description,
            action: FilledButton.icon(
              onPressed: () => _edit(context, ref, data),
              icon: const Icon(Icons.add),
              label: const Text('Ajouter une fiche'),
            ),
          ),
          if (type == CommitmentType.debt ||
              type == CommitmentType.loan ||
              type == CommitmentType.savingsGoal)
            InfoBanner(switch (type) {
              CommitmentType.debt => 'Dette = somme que vous devez. Un emprunt reçu augmente la trésorerie et la dette, sans être une recette commerciale. Un remboursement du capital réduit la dette. Notez séparément les intérêts en dépense et liez chaque mouvement à cette fiche.',
              CommitmentType.loan => 'Créance = somme qu’un tiers vous doit. Le prêt accordé sort du compte ; le remboursement reçu diminue cette créance, sans être une vente. Utilisez le solde antérieur seulement si le prêt existait avant votre suivi, sans le doubler par une nouvelle écriture.',
              _ => 'Un projet est un objectif, pas un paiement. Les versements d’épargne déplacent l’argent vers une réserve. L’achat final se note séparément en dépense lorsqu’il a lieu. Ne comptez pas une réserve et un achat comme deux dépenses.',
            }),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              Metric(
                type == CommitmentType.loan
                    ? 'À récupérer'
                    : type == CommitmentType.debt
                    ? 'Dette restante'
                    : type == CommitmentType.savingsGoal
                    ? 'Épargne constituée'
                    : type == CommitmentType.tontine
                    ? 'Position nette'
                    : 'Prévu ce mois',
                moneyBase(
                  data,
                  type == CommitmentType.fixedCharge
                      ? rows.fold(
                          0,
                          (s, c) => s + service.planned(data, c, month),
                        )
                      : balance,
                ),
              ),
              if (type != CommitmentType.loan)
                Metric(
                  'Reste à verser ce mois',
                  moneyBase(data, remaining),
                  color: remaining > 0 ? AppColors.amber : AppColors.green,
                ),
            ],
          ),
          if (type == CommitmentType.tontine)
            const InfoBanner(
              'Une position nette négative signifie que vous avez reçu davantage que vous n’avez cotisé. Les cotisations futures restent à honorer. Créez une fiche distincte par cycle.',
            ),
          if (rows.isEmpty)
            EmptyState(
              'Aucune fiche pour le moment',
              'Ajoutez vos informations pour activer le suivi et les rappels. Aucun mouvement d’argent ne sera créé par cette fiche.',
              action: OutlinedButton(
                onPressed: () => _edit(context, ref, data),
                child: const Text('Créer ma première fiche'),
              ),
            ),
          for (final c in rows)
            Surface(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final planned = service.planned(data, c, month),
                      paid = service.paidThisMonth(data, c, month),
                      left = service.remaining(data, c, month),
                      outstanding = service.outstanding(data, c, through);
                  final overdue =
                      c.dueDate != null &&
                      c.dueDate!.isBefore(DateTime.now()) &&
                      ((type == CommitmentType.loan ||
                              type == CommitmentType.debt)
                          ? outstanding > 0
                          : type == CommitmentType.savingsGoal
                          ? outstanding < c.targetAmount
                          : false);
                  final progress = c.targetAmount <= 0
                      ? 0.0
                      : (outstanding / c.targetAmount).clamp(0, 1).toDouble();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 14,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.name,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '${c.frequency.label}${c.active ? '' : ' · Désactivé'}${c.dueDate == null ? '' : ' · Échéance ${shortDate(c.dueDate!)}'}',
                                  style: TextStyle(
                                    color: overdue
                                        ? AppColors.danger
                                        : AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (v) async {
                              if (v == 'edit') {
                                await _edit(context, ref, data, existing: c);
                              }
                              if (v == 'delete' &&
                                  context.mounted &&
                                  await confirmSensitiveAction(
                                    context,
                                    'Supprimer cette fiche ?',
                                    'Seules les fiches sans opération liée peuvent être supprimées.',
                                  )) {
                                if (context.mounted) {
                                  await perform(
                                    context,
                                    () => ref
                                        .read(
                                          financeControllerProvider.notifier,
                                        )
                                        .deleteCommitment(c.id),
                                  );
                                }
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Modifier / désactiver'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Supprimer'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 30,
                        runSpacing: 12,
                        children: [
                          if (type != CommitmentType.loan)
                            _stat('Prévu ce mois', moneyBase(data, planned)),
                          _stat(
                            type == CommitmentType.loan
                                ? 'Remboursé ce mois'
                                : 'Versé ce mois',
                            moneyBase(data, paid),
                          ),
                          if (type == CommitmentType.loan ||
                              type == CommitmentType.debt)
                            _stat(
                              'Solde restant',
                              moneyBase(data, outstanding),
                            ),
                          if (type == CommitmentType.tontine) ...[
                            _stat(
                              'Réception attendue',
                              moneyBase(data, c.amount * c.members),
                            ),
                            _stat('Mon rang', '${c.rank} / ${c.members}'),
                          ],
                          if (type == CommitmentType.savingsGoal) ...[
                            _stat('Objectif', moneyBase(data, c.targetAmount)),
                            _stat('Constitué', moneyBase(data, outstanding)),
                            if (c.dueDate != null)
                              _stat(
                                'Conseillé par mois',
                                moneyBase(
                                  data,
                                  (math.max(0, c.targetAmount - outstanding) /
                                          math.max(
                                            1,
                                            (c.dueDate!.year - month.year) *
                                                    12 +
                                                c.dueDate!.month -
                                                month.month,
                                          ))
                                      .ceil(),
                                ),
                              ),
                          ],
                        ],
                      ),
                      if (type == CommitmentType.savingsGoal)
                        LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(4),
                          color: AppColors.green,
                          backgroundColor: AppColors.background,
                        ),
                      if (c.note.isNotEmpty)
                        Text(
                          c.note,
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _record(context, data, c),
                            icon: const Icon(Icons.add, size: 18),
                            label: Text(
                              type == CommitmentType.loan
                                  ? 'Noter un remboursement reçu'
                                  : 'Noter un versement',
                            ),
                          ),
                          if (type == CommitmentType.tontine)
                            TextButton(
                              onPressed: () =>
                                  _record(context, data, c, alternative: true),
                              child: const Text('Noter la réception'),
                            ),
                          if (type == CommitmentType.loan)
                            TextButton(
                              onPressed: () =>
                                  _record(context, data, c, alternative: true),
                              child: const Text('Noter un nouveau prêt'),
                            ),
                          if (type == CommitmentType.debt)
                            TextButton(
                              onPressed: () =>
                                  _record(context, data, c, alternative: true),
                              child: const Text('Noter un emprunt reçu'),
                            ),
                          if (type != CommitmentType.loan)
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Text(
                                'Reste ce mois : ${moneyBase(data, left)}',
                                style: TextStyle(
                                  color: left > 0
                                      ? AppColors.amber
                                      : AppColors.green,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      );
    },
  );
  Widget _stat(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17),
      ),
    ],
  );
  Future<void> _record(
    BuildContext context,
    FinanceData data,
    CommitmentModel c, {
    bool alternative = false,
  }) {
    final operation = switch (type) {
      CommitmentType.loan =>
        alternative ? OperationType.loan : OperationType.loanRepayment,
      CommitmentType.debt =>
        alternative ? OperationType.borrowing : OperationType.debtRepayment,
      CommitmentType.tontine =>
        alternative
            ? OperationType.tontineReceipt
            : OperationType.tontineContribution,
      CommitmentType.savingsGoal => OperationType.savings,
      CommitmentType.fixedCharge => OperationType.expense,
    };
    final category =
        type == CommitmentType.fixedCharge || type == CommitmentType.savingsGoal
        ? c.categoryId
        : data.categories.firstWhere((e) => e.type == operation).id;
    return showTransactionEditor(
      context,
      categoryId: category,
      commitmentId: c.id,
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    FinanceData data, {
    CommitmentModel? existing,
  }) {
    final service = const FinanceService();
    final allowedType = switch (type) {
      CommitmentType.fixedCharge => OperationType.expense,
      CommitmentType.savingsGoal => OperationType.savings,
      CommitmentType.tontine => OperationType.tontineContribution,
      CommitmentType.loan => OperationType.loan,
      CommitmentType.debt => OperationType.debtRepayment,
    };
    final choices = {
      for (final c in data.categories.where(
        (c) => c.type == allowedType && !c.archived,
      ))
        c.id: c.name,
    };
    return showRecordEditor(
      context,
      title: existing == null
          ? 'Nouvelle fiche · ${type.label}'
          : 'Modifier la fiche',
      description: 'Cette fiche définit un engagement. Enregistrez séparément les paiements réels dans le journal.',
      fields: [
        EditorField(
          'name',
          type == CommitmentType.loan
              ? 'Personne et objet du prêt'
              : type == CommitmentType.debt
              ? 'Créancier et objet'
              : 'Nom de la fiche',
          initial: existing?.name,
        ),
        EditorField(
          'category',
          'Catégorie',
          kind: FieldKind.choice,
          initial: existing?.categoryId ?? choices.keys.firstOrNull,
          choices: choices,
        ),
        if (type != CommitmentType.loan)
          EditorField(
            'amount',
            type == CommitmentType.tontine
                ? 'Montant de chaque cotisation'
                : 'Montant de chaque versement prévu',
            kind: FieldKind.money,
            initial: service.baseToDisplay(data, existing?.amount ?? 0),
            currency: data.settings.defaultCurrency,
          ),
        if (type != CommitmentType.loan)
          EditorField(
            'frequency',
            'Périodicité',
            kind: FieldKind.choice,
            initial: existing?.frequency.name ?? Frequency.monthly.name,
            choices: {for (final f in Frequency.values) f.name: f.label},
          ),
        EditorField(
          'start',
          'Première échéance / date de début',
          kind: FieldKind.date,
          initial: existing?.startDate ?? DateTime.now(),
          help: 'Le jour de cette date sert aux échéances récurrentes.',
        ),
        if (type != CommitmentType.fixedCharge)
          EditorField(
            'due',
            type == CommitmentType.tontine
                ? 'Réception prévue'
                : 'Date objectif / fin prévue',
            kind: FieldKind.date,
            required: false,
            initial: existing?.dueDate,
          ),
        if (type == CommitmentType.savingsGoal)
          EditorField(
            'target',
            'Montant cible',
            kind: FieldKind.money,
            initial: service.baseToDisplay(data, existing?.targetAmount ?? 0),
            currency: data.settings.defaultCurrency,
          ),
        if (type != CommitmentType.fixedCharge)
          EditorField(
            'opening',
            type == CommitmentType.savingsGoal
                ? 'Épargne déjà constituée avant le suivi'
                : 'Solde antérieur au suivi',
            kind: FieldKind.money,
            initial: service.baseToDisplay(data, existing?.openingBalance ?? 0),
            currency: data.settings.defaultCurrency,
            help: 'Dans la devise principale. Ne recopiez pas ici un mouvement déjà présent dans le journal.',
          ),
        if (type == CommitmentType.tontine) ...[
          EditorField(
            'members',
            'Nombre de membres',
            kind: FieldKind.integer,
            initial: existing?.members ?? 1,
          ),
          EditorField(
            'rank',
            'Mon rang',
            kind: FieldKind.integer,
            initial: existing?.rank ?? 1,
          ),
        ],
        EditorField(
          'active',
          'Fiche active',
          kind: FieldKind.toggle,
          initial: existing?.active ?? true,
        ),
        EditorField(
          'note',
          'Objet / notes',
          kind: FieldKind.multiline,
          required: false,
          initial: existing?.note,
        ),
      ],
      onSave: (v) async {
        if (existing?.active == true &&
            v['active'] == false &&
            !await confirmSensitiveAction(
              context,
              'Désactiver cette fiche ?',
              'Les nouvelles échéances et les rappels de cette fiche seront arrêtés. Son historique sera conservé. Vous pourrez la réactiver depuis Modifier.',
              phrase: 'DESACTIVER',
            )) {
          return;
        }
        await ref
            .read(financeControllerProvider.notifier)
            .saveCommitment(
              CommitmentModel(
                id: existing?.id ?? const Uuid().v4(),
                name: v['name'],
                type: type,
                categoryId: v['category'],
                startDate: v['start'],
                amount: v['amount'] == null
                    ? 0
                    : service.displayToBase(data, v['amount'] as int),
                frequency: Frequency.values.byName(
                  v['frequency'] ?? Frequency.once.name,
                ),
                dueDate: v['due'],
                targetAmount: v['target'] == null
                    ? 0
                    : service.displayToBase(data, v['target'] as int),
                openingBalance: v['opening'] == null
                    ? 0
                    : service.displayToBase(data, v['opening'] as int),
                members: v['members'] ?? 1,
                rank: v['rank'] ?? 1,
                active: v['active'],
                note: v['note'] ?? '',
              ),
            );
      },
    );
  }
}
