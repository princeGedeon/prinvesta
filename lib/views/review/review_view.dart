import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../controllers/finance_controller.dart';
import '../../core/formatters.dart';
import '../../models/finance_data.dart';
import '../../services/finance_service.dart';
import '../widgets/page_widgets.dart';
import '../widgets/record_editor.dart';

class ReviewView extends StatelessWidget {
  const ReviewView({super.key});
  @override
  Widget build(BuildContext context) => FinanceBody(
    builder: (context, ref, data, month) {
      final service = ref.read(financeServiceProvider),
          s = service.summarize(data, month);
      final review = data.reviews
          .where((r) => sameMonth(r.month, month))
          .firstOrNull;
      final savingsBudget = data.budgets
          .where(
            (b) =>
                sameMonth(b.month, month) &&
                data.category(b.categoryId).type == OperationType.savings,
          )
          .fold(0, (s, b) => s + b.amount);
      final costs =
          data.categories
              .where((c) => c.type.consumption)
              .map(
                (c) => (category: c, amount: service.spent(data, c.id, month)),
              )
              .where((e) => e.amount > 0)
              .toList()
            ..sort((a, b) => b.amount.compareTo(a.amount));
      final optional =
          service
              .inMonth(data, month)
              .where(
                (t) =>
                    data.category(t.categoryId).type.consumption &&
                    !(t.essentialOverride ??
                        data.category(t.categoryId).essential),
              )
              .toList()
            ..sort((a, b) => b.amount.compareTo(a.amount));
      final exceeded = costs
          .where(
            (e) =>
                service.budget(data, e.category.id, month) > 0 &&
                e.amount > service.budget(data, e.category.id, month),
          )
          .toList();
      bool settled(CommitmentType type) => data.commitments
          .where((c) => c.type == type)
          .every((c) => service.remaining(data, c, month) == 0);
      final engagements = {
        'Dîme et dons': s.donationDue == 0,
        'Épargne prévue': s.savings >= savingsBudget,
        'Charges fixes': settled(CommitmentType.fixedCharge),
        'Tontines': settled(CommitmentType.tontine),
        'Mensualités de dettes': settled(CommitmentType.debt),
        'Enveloppes': exceeded.isEmpty,
      };
      return PageContent(
        children: [
          PageHeading(
            'Bilan du mois',
            'Comprendre ce qui s’est passé et décider d’une mesure concrète pour le mois suivant.',
            action: FilledButton.icon(
              onPressed: () => showRecordEditor(
                context,
                title: 'Mon bilan de ${monthLabel(month)}',
                fields: [
                  EditorField(
                    'rating',
                    'Ma note sur 10',
                    kind: FieldKind.integer,
                    initial: review?.rating ?? 5,
                  ),
                  EditorField(
                    'positive',
                    'Ce qui s’est bien passé',
                    kind: FieldKind.multiline,
                    required: false,
                    initial: review?.positive,
                  ),
                  EditorField(
                    'regrets',
                    'Les dépenses que je regrette',
                    kind: FieldKind.multiline,
                    required: false,
                    initial: review?.regrets,
                  ),
                  EditorField(
                    'actions',
                    'Mes mesures pour le mois prochain',
                    kind: FieldKind.multiline,
                    required: false,
                    initial: review?.actions,
                  ),
                ],
                onSave: (v) => ref
                    .read(financeControllerProvider.notifier)
                    .saveReview(
                      ReviewModel(
                        month: month,
                        rating: v['rating'],
                        positive: v['positive'],
                        regrets: v['regrets'],
                        actions: v['actions'],
                      ),
                    ),
              ),
              icon: const Icon(Icons.edit_note),
              label: const Text('Écrire mon bilan'),
            ),
          ),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              Metric(
                'Engagements respectés',
                '${engagements.values.where((v) => v).length} / 6',
              ),
              Metric(
                'Dépenses facultatives',
                moneyBase(
                  data,
                  optional.fold(
                    0,
                    (s, t) => s + service.transactionToBase(data, t),
                  ),
                ),
                color: AppColors.amber,
              ),
              Metric(
                'Ma note',
                review == null ? 'À renseigner' : '${review.rating} / 10',
              ),
            ],
          ),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Les questions Kakeibo',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                _line('Combien ai-je reçu ?', moneyBase(data, s.income)),
                _line(
                  'Combien voulais-je épargner ?',
                  moneyBase(data, savingsBudget),
                ),
                _line(
                  'Combien ai-je réellement épargné ?',
                  moneyBase(data, s.savings),
                ),
                _line(
                  'Combien ai-je dépensé (consommation, famille et dons) ?',
                  moneyBase(data, s.expenses + s.family + s.donations),
                ),
                const Divider(height: 28),
                Text(
                  'Comment m’améliorer ?',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  review?.actions.isNotEmpty == true
                      ? review!.actions
                      : 'Écrivez votre mesure pour le prochain mois.',
                ),
              ],
            ),
          ),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mes engagements',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                for (final e in engagements.entries)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(e.key),
                    trailing: Icon(
                      e.value
                          ? Icons.check_circle_outline
                          : Icons.pending_outlined,
                      color: e.value ? AppColors.green : AppColors.amber,
                    ),
                  ),
                const Text(
                  'Une rubrique sans engagement configuré n’ajoute pas d’obligation financière.',
                ),
              ],
            ),
          ),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Les cinq postes les plus coûteux',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (costs.isEmpty)
                  const Text(
                    'Aucune dépense de consommation ou de famille pour ce mois.',
                  ),
                for (final e in costs.take(5))
                  _line(e.category.name, moneyBase(data, e.amount)),
              ],
            ),
          ),
          if (exceeded.isNotEmpty)
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Enveloppes dépassées',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  for (final e in exceeded)
                    _line(
                      e.category.name,
                      '+ ${moneyBase(data, e.amount - service.budget(data, e.category.id, month))}',
                    ),
                ],
              ),
            ),
          if (optional.isNotEmpty)
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dépenses facultatives à examiner',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  for (final t in optional.take(10))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(data.category(t.categoryId).name),
                      subtitle: Text(
                        '${shortDate(t.date)}${t.note.isEmpty ? '' : ' · ${t.note}'}',
                      ),
                      trailing: Text(
                        money(
                          t.amount,
                          currency: data.account(t.accountId).currency,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (review != null)
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mes notes',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Points positifs',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    review.positive.isEmpty ? 'Non renseigné' : review.positive,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Regrets',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    review.regrets.isEmpty ? 'Non renseigné' : review.regrets,
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 16),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
