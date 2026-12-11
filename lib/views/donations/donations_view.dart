import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../controllers/finance_controller.dart';
import '../../core/formatters.dart';
import '../../models/finance_data.dart';
import '../../services/finance_service.dart';
import '../transactions/transaction_editor.dart';
import '../widgets/page_widgets.dart';

class DonationsView extends StatelessWidget {
  const DonationsView({super.key});
  @override
  Widget build(BuildContext context) => FinanceBody(
    builder: (context, ref, data, month) {
      final service = ref.read(financeServiceProvider),
          s = service.summarize(data, month);
      final categories = data.categories
          .where((c) => c.type == OperationType.donation)
          .toList();
      final paid =
          service
              .inMonth(data, month)
              .where(
                (t) =>
                    data.category(t.categoryId).type == OperationType.donation,
              )
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date));
      return PageContent(
        children: [
          PageHeading(
            'Dîme et dons',
            'Calculer ce qui est à réserver, puis confirmer les versements réellement effectués.',
            action: FilledButton.icon(
              onPressed: categories.isEmpty
                  ? null
                  : () => showTransactionEditor(
                      context,
                      categoryId: categories.first.id,
                    ),
              icon: const Icon(Icons.volunteer_activism_outlined),
              label: const Text('Noter un versement'),
            ),
          ),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              Metric(
                'Dons théoriques du mois',
                moneyBase(data, s.donationTheoretical),
              ),
              Metric(
                'Déjà versé ce mois',
                moneyBase(data, s.donations),
                color: AppColors.green,
              ),
              Metric(
                data.settings.carryDonations
                    ? 'Reste cumulé à verser'
                    : 'Reste du mois à verser',
                moneyBase(data, s.donationDue),
                color: s.donationDue > 0 ? AppColors.amber : AppColors.green,
              ),
            ],
          ),
          InfoBanner(
            data.settings.titheRules.every((r) => r.basisPoints == 0)
                ? 'Le calcul automatique est désactivé. Vous pouvez toujours enregistrer des dons.'
                : 'Le taux dépend de la date de chaque revenu. Les cadeaux et remboursements exclus ne créent pas de réserve. Un rappel n’enregistre jamais de paiement.',
          ),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mes règles',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                for (final rule in [
                  ...data.settings.titheRules,
                ]..sort((a, b) => a.from.compareTo(b.from)))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.rule_outlined,
                      color: context.appColors.primary,
                    ),
                    title: Text(
                      '${(rule.basisPoints / 100).toStringAsFixed(rule.basisPoints % 100 == 0 ? 0 : 2)} % des revenus éligibles',
                    ),
                    subtitle: Text('À partir du ${shortDate(rule.from)}'),
                  ),
                TextButton(
                  onPressed: () => context.go('/settings'),
                  child: const Text('Modifier mes règles et rappels'),
                ),
              ],
            ),
          ),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dîme, offrandes et autres dons',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                for (final c in categories)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.name),
                    trailing: Text(
                      moneyBase(data, service.spent(data, c.id, month)),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onTap: () =>
                        showTransactionEditor(context, categoryId: c.id),
                  ),
              ],
            ),
          ),
          if (paid.isEmpty)
            const EmptyState(
              'Aucun versement enregistré ce mois',
              'Après avoir donné, notez le versement pour réduire la réserve correspondante.',
              icon: Icons.volunteer_activism_outlined,
            )
          else
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Historique du mois',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  for (final t in paid)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(data.category(t.categoryId).name),
                      subtitle: Text(shortDate(t.date)),
                      trailing: Text(
                        money(
                          t.amount,
                          currency: data.account(t.accountId).currency,
                        ),
                      ),
                      onTap: () =>
                          showTransactionEditor(context, transaction: t),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
