import 'package:material_ui/material_ui.dart';

import '../../controllers/finance_controller.dart';
import '../../models/finance_data.dart';
import '../../services/finance_service.dart';
import '../transactions/transaction_editor.dart';
import '../widgets/page_widgets.dart';

class FamilyView extends StatelessWidget {
  const FamilyView({super.key});
  @override
  Widget build(BuildContext context) => FinanceBody(
    builder: (context, ref, data, month) {
      final service = ref.read(financeServiceProvider);
      final categories = data.categories
          .where((c) => c.type == OperationType.family)
          .toList();
      final rows = service
          .inMonth(data, month)
          .where(
            (t) => data.category(t.categoryId).type == OperationType.family,
          )
          .toList();
      final annual = data.transactions
          .where(
            (t) =>
                t.date.year == month.year &&
                !t.date.isAfter(service.endOfMonth(month)) &&
                data.category(t.categoryId).type == OperationType.family,
          )
          .fold(0, (s, t) => s + service.transactionToBase(data, t));
      return PageContent(
        children: [
          PageHeading(
            'Soutien familial',
            'La famille reste distincte des dons, des prêts et des remboursements.',
            action: FilledButton.icon(
              onPressed: categories.isEmpty
                  ? null
                  : () => showTransactionEditor(
                      context,
                      categoryId: categories.first.id,
                    ),
              icon: const Icon(Icons.add),
              label: const Text('Noter une aide'),
            ),
          ),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              Metric(
                'Aides de ce mois',
                moneyBase(
                  data,
                  rows.fold(
                    0,
                    (s, t) => s + service.transactionToBase(data, t),
                  ),
                ),
              ),
              Metric('Depuis janvier', moneyBase(data, annual)),
            ],
          ),
          for (final c in categories)
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          c.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      Text(
                        moneyBase(data, service.spent(data, c.id, month)),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      IconButton(
                        tooltip: 'Ajouter une aide',
                        onPressed: () =>
                            showTransactionEditor(context, categoryId: c.id),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  Text(
                    'Enveloppe : ${moneyBase(data, service.budget(data, c.id, month))}',
                  ),
                  for (final reason
                      in rows
                          .where((t) => t.categoryId == c.id)
                          .map(
                            (t) => t.familyHelp.isEmpty
                                ? 'Non précisé'
                                : t.familyHelp,
                          )
                          .toSet())
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(reason),
                      trailing: Text(
                        moneyBase(
                          data,
                          rows
                              .where(
                                (t) =>
                                    t.categoryId == c.id &&
                                    (t.familyHelp.isEmpty
                                            ? 'Non précisé'
                                            : t.familyHelp) ==
                                        reason,
                              )
                              .fold(
                                0,
                                (s, t) =>
                                    s + service.transactionToBase(data, t),
                              ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          const InfoBanner(
            'Pour ajouter un bénéficiaire, créez une catégorie de type Famille dans les paramètres. Son identifiant reste stable même si vous renommez la catégorie.',
          ),
        ],
      );
    },
  );
}
