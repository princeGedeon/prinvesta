import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../controllers/finance_controller.dart';
import '../../controllers/reminder_controller.dart';
import '../../core/formatters.dart';
import '../../models/finance_data.dart';
import '../transactions/transaction_editor.dart';
import '../widgets/page_widgets.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});
  @override
  Widget build(BuildContext context) => FinanceBody(
    builder: (context, ref, data, month) {
      final finance = ref.read(financeServiceProvider),
          summary = finance.summarize(data, month);
      final upcoming = ref.watch(remindersProvider).take(4).toList();
      final recent = finance.inMonth(data, month).toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      final budgetedIncome = data.budgets
          .where(
            (b) =>
                sameMonth(b.month, month) &&
                data.category(b.categoryId).type == OperationType.income,
          )
          .fold(0, (s, b) => s + b.amount);
      final assigned = data.budgets
          .where(
            (b) =>
                sameMonth(b.month, month) &&
                !data.category(b.categoryId).type.incoming &&
                data.category(b.categoryId).type != OperationType.transfer,
          )
          .fold(0, (s, b) => s + b.amount);
      return PageContent(
        children: [
          PageHeading(
            'Mon tableau de bord',
            'Chaque montant a une destination. Voici ce qui est réellement disponible, toutes devises converties en FCFA.',
            action: FilledButton.icon(
              onPressed: () => showTransactionEditor(context),
              icon: const Icon(Icons.add),
              label: const Text('Nouvelle opération'),
            ),
          ),
          if (data.transactions.isEmpty)
            InfoBanner(
              'Votre espace est prêt. Commencez par définir vos enveloppes ou importez votre classeur dans Importer et exporter.',
            ),
          if (data.accounts.any(
            (a) => a.openingDate.isAfter(finance.endOfMonth(month)),
          ))
            const InfoBanner(
              'Certains comptes ne disposent pas de relevé à cette date. Le disponible et le patrimoine historiques sont incomplets.',
              warning: true,
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              final available = Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          color: Color(0xFFB4C7E0),
                          size: 22,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Disponible pour les dépenses libres',
                          style: TextStyle(color: Colors.white, fontSize: 15),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        money(summary.available),
                        style: TextStyle(
                          fontSize: 46,
                          letterSpacing: -1.6,
                          fontWeight: FontWeight.w700,
                          color: summary.available < 0
                              ? const Color(0xFFFFB8BF)
                              : Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Divider(color: Color(0xFF435873)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 32,
                      runSpacing: 12,
                      children: [
                        _lightMetric('Argent courant', money(summary.cash)),
                        _lightMetric('Déjà réservé', money(summary.reserved)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      summary.available < 0
                          ? 'Vos engagements dépassent votre argent courant. Révisez les enveloppes avant de dépenser.'
                          : 'Ce montant exclut les engagements et l’épargne encore à financer.',
                      style: const TextStyle(
                        color: Color(0xFFC1CFE0),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              );
              final allocation = Surface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Budget à base zéro',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 20),
                    _line('Revenus prévus', money(budgetedIncome)),
                    _line('Enveloppes affectées', money(assigned)),
                    const Divider(height: 28),
                    _line(
                      'Reste à répartir',
                      money(budgetedIncome - assigned),
                      bold: true,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      budgetedIncome == 0
                          ? 'Définissez vos revenus attendus et vos plafonds dans Budgets.'
                          : budgetedIncome == assigned
                          ? 'Chaque franc prévu a une destination.'
                          : budgetedIncome > assigned
                          ? 'Affectez le reste à une enveloppe ou un projet.'
                          : 'Vous avez prévu plus que vos revenus attendus.',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => context.go('/budgets'),
                      child: const Text('Ajuster mes enveloppes'),
                    ),
                  ],
                ),
              );
              return constraints.maxWidth >= 1000
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: available),
                        const SizedBox(width: 20),
                        Expanded(flex: 2, child: allocation),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 20,
                      children: [available, allocation],
                    );
            },
          ),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              Metric(
                'Revenus encaissés',
                money(summary.income),
                color: AppColors.green,
              ),
              Metric('Consommation', money(summary.expenses)),
              Metric('Soutien familial', money(summary.family)),
              Metric(
                'Épargne nette',
                money(summary.savings),
                color: AppColors.blue,
              ),
              Metric(
                'Dons versés',
                money(summary.donations),
                detail: 'À verser : ${money(summary.donationDue)}',
              ),
              Metric('Patrimoine financier net', money(summary.netWorth)),
            ],
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final commitments = Surface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Argent déjà promis',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 14),
                    for (final e in summary.reserves.entries)
                      _line(e.key, money(e.value)),
                    const Divider(height: 26),
                    _line(
                      'Réserve totale',
                      money(summary.reserved),
                      bold: true,
                    ),
                  ],
                ),
              );
              final reminders = Surface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'À ne pas oublier',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Tous les rappels',
                          onPressed: () => context.go('/reminders'),
                          icon: const Icon(Icons.notifications_none),
                        ),
                      ],
                    ),
                    for (final r in upcoming)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        leading: const Icon(
                          Icons.event_outlined,
                          size: 20,
                          color: AppColors.blue,
                        ),
                        title: Text(
                          r.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${shortDate(r.dueDate)} · ${r.detail}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => context.go(r.route),
                      ),
                  ],
                ),
              );
              return constraints.maxWidth > 950
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: commitments),
                        const SizedBox(width: 20),
                        Expanded(child: reminders),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 20,
                      children: [commitments, reminders],
                    );
            },
          ),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Répartition de mes revenus',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Plafonds pour les besoins et envies ; objectifs minimums pour l’épargne et les dons.',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 20),
                for (final group in [
                  BudgetGroup.needs,
                  BudgetGroup.wants,
                  BudgetGroup.savings,
                  BudgetGroup.donations,
                ])
                  Builder(
                    builder: (context) {
                      final actual = finance
                          .inMonth(data, month)
                          .where(
                            (t) =>
                                data.category(t.categoryId).group == group &&
                                !data.category(t.categoryId).type.incoming,
                          )
                          .fold(
                            0,
                            (s, t) => s + finance.transactionToBase(data, t),
                          );
                      final target = switch (group) {
                        BudgetGroup.needs => data.settings.needsPercent,
                        BudgetGroup.wants => data.settings.wantsPercent,
                        BudgetGroup.savings => data.settings.savingsPercent,
                        _ => data.settings.donationsPercent,
                      };
                      final ratio = summary.income == 0
                          ? 0.0
                          : math.max(0, actual / summary.income);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Column(
                          children: [
                            _line(
                              '${group.label} · cible $target %',
                              '${summary.income == 0 ? '—' : (ratio * 100).toStringAsFixed(1)} %   ${money(actual)}',
                            ),
                            const SizedBox(height: 7),
                            LinearProgressIndicator(
                              value: ratio.clamp(0, 1).toDouble(),
                              minHeight: 7,
                              borderRadius: BorderRadius.circular(4),
                              color: group == BudgetGroup.donations
                                  ? AppColors.amber
                                  : group == BudgetGroup.savings
                                  ? AppColors.green
                                  : AppColors.blue,
                              backgroundColor: AppColors.background,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Dernières opérations du mois',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.go('/transactions'),
                      child: const Text('Tout voir'),
                    ),
                  ],
                ),
                if (recent.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text('Aucune opération pour le mois sélectionné.'),
                  ),
                for (final t in recent.take(8))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(data.category(t.categoryId).name),
                    subtitle: Text(shortDate(t.date)),
                    trailing: Text(
                      money(
                        t.amount,
                        currency: data.account(t.accountId).currency,
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onTap: () => showTransactionEditor(context, transaction: t),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
  Widget _lightMetric(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(color: Color(0xFFB4C7E0), fontSize: 12),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 18,
        ),
      ),
    ],
  );
  Widget _line(String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}
