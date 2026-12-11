import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../controllers/app_preferences_controller.dart';
import '../../controllers/finance_controller.dart';
import '../../controllers/reminder_controller.dart';
import '../../core/formatters.dart';
import '../../models/app_preferences.dart';
import '../../models/finance_data.dart';
import '../../services/finance_service.dart';
import '../transactions/transaction_details.dart';
import '../transactions/transaction_editor.dart';
import '../widgets/category_picker.dart';
import '../widgets/currency_switcher.dart';
import '../widgets/page_widgets.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});
  @override
  Widget build(BuildContext context) => FinanceBody(
    builder: (context, ref, data, month) {
      final finance = ref.read(financeServiceProvider),
          summary = finance.summarize(data, month);
      final preferences =
          ref.watch(appPreferencesProvider).value ?? const AppPreferences();
      final simple = preferences.simpleMode;
      final plannedIncome = finance.plannedIncome(data, month),
          plannedExpense = finance.plannedExpense(data, month),
          plannedCount = finance.plannedInMonth(data, month).length;
      final duePlans = finance
          .plannedInMonth(data, month)
          .where((e) => !e.date.isAfter(DateTime.now()))
          .toList();
      final upcoming = ref.watch(remindersProvider).take(4).toList();
      final recent = finance.inMonth(data, month).toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      if (MediaQuery.sizeOf(context).width < 700) {
        return _MobileDashboard(
          data: data,
          month: month,
          summary: summary,
          recent: recent,
          ref: ref,
        );
      }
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
            'Chaque montant a une destination. Voici ce qui est réellement disponible, toutes devises converties en ${data.settings.defaultCurrency.label}.',
            action: Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                CurrencySwitcher(data: data, compact: true),
                FilledButton.icon(
                  onPressed: () async {
                    final selected = await showCategoryPicker(
                      context,
                      data,
                      title: 'Que voulez-vous ajouter ?',
                    );
                    if (selected != null && context.mounted) {
                      await showTransactionEditor(
                        context,
                        categoryId: selected.id,
                      );
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Nouvelle opération'),
                ),
              ],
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
          if (duePlans.isNotEmpty)
            Surface(
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.blue.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.event_available_outlined,
                      color: AppColors.blue,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          duePlans.length == 1
                              ? '1 échéance planifiée à traiter'
                              : '${duePlans.length} échéances planifiées à traiter',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          duePlans.any(
                                (e) =>
                                    e.plan.actionMode ==
                                    PlanActionMode.automatic,
                              )
                              ? 'Les échéances automatiques sont comptabilisées à l’ouverture. Vérifiez les autres.'
                              : 'Vérifiez-les puis comptabilisez-les depuis la planification.',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/planning'),
                    child: const Text('Ouvrir'),
                  ),
                ],
              ),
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
                        moneyBase(data, summary.available),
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
                        _lightMetric(
                          'Argent courant',
                          moneyBase(data, summary.cash),
                        ),
                        _lightMetric(
                          'Déjà réservé',
                          moneyBase(data, summary.reserved),
                        ),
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
                    _line('Revenus prévus', moneyBase(data, budgetedIncome)),
                    _line('Enveloppes affectées', moneyBase(data, assigned)),
                    const Divider(height: 28),
                    _line(
                      'Reste à répartir',
                      moneyBase(data, budgetedIncome - assigned),
                      bold: true,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      budgetedIncome == 0
                          ? 'Définissez vos revenus attendus et vos plafonds dans Budgets.'
                          : budgetedIncome == assigned
                          ? 'Chaque montant prévu a une destination.'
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
              return simple
                  ? available
                  : constraints.maxWidth >= 1000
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
                moneyBase(data, summary.income),
                color: AppColors.green,
              ),
              Metric('Consommation', moneyBase(data, summary.expenses)),
              Metric(
                'Épargne nette',
                moneyBase(data, summary.savings),
                color: AppColors.blue,
              ),
              Metric(
                'Patrimoine financier net',
                moneyBase(data, summary.netWorth),
              ),
              if (!simple) ...[
                Metric('Soutien familial', moneyBase(data, summary.family)),
                Metric(
                  'Dons versés',
                  moneyBase(data, summary.donations),
                  detail: 'À verser : ${moneyBase(data, summary.donationDue)}',
                ),
                Metric(
                  'Projection planifiée',
                  moneyBase(data, plannedIncome - plannedExpense),
                  detail: plannedCount == 0
                      ? 'Aucune échéance ce mois'
                      : '$plannedCount échéance(s) non comptabilisée(s)',
                  color: plannedIncome - plannedExpense < 0
                      ? AppColors.amber
                      : AppColors.blue,
                ),
              ],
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
                      _line(e.key, moneyBase(data, e.value)),
                    const Divider(height: 26),
                    _line(
                      'Réserve totale',
                      moneyBase(data, summary.reserved),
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
              return simple
                  ? reminders
                  : constraints.maxWidth > 950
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
          if (!simple)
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
                                '${summary.income == 0 ? '—' : (ratio * 100).toStringAsFixed(1)} %   ${moneyBase(data, actual)}',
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
                                backgroundColor: Theme.of(context).dividerColor,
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

class _MobileDashboard extends StatelessWidget {
  const _MobileDashboard({
    required this.data,
    required this.month,
    required this.summary,
    required this.recent,
    required this.ref,
  });
  final FinanceData data;
  final DateTime month;
  final FinanceSummary summary;
  final List<TransactionModel> recent;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final finance = ref.read(financeServiceProvider);
    final plannedCount = finance.plannedInMonth(data, month).length;
    final plannedNet =
        finance.plannedIncome(data, month) -
        finance.plannedExpense(data, month);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mon tableau de bord',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      monthLabel(month),
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              CurrencySwitcher(data: data, compact: true),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                onPressed: () => context.go('/more'),
                icon: const Icon(Icons.grid_view_outlined),
                tooltip: 'Plus d’outils',
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Disponible',
                  style: TextStyle(color: Color(0xFFB4C7E0), fontSize: 13),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    moneyBase(data, summary.available),
                    style: TextStyle(
                      color: summary.available < 0
                          ? const Color(0xFFFFB8BF)
                          : Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _MobileMetric(
                        'Revenus',
                        moneyBase(data, summary.income),
                        const Color(0xFF9BE3B8),
                      ),
                    ),
                    Expanded(
                      child: _MobileMetric(
                        'Dépenses',
                        moneyBase(data, summary.expenses),
                        const Color(0xFFFFB8BF),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: () => _pickCategory(
              context,
              data,
              title: 'Que voulez-vous ajouter ?',
            ),
            icon: const Icon(Icons.add),
            label: const Text('Ajouter une opération'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
          Text(
            'Ajouter rapidement',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.2,
            children: [
              _QuickAction(
                icon: Icons.call_received,
                label: 'Revenu',
                color: AppColors.green,
                onTap: () => _pickCategory(
                  context,
                  data,
                  type: OperationType.income,
                  title: 'Choisir un revenu',
                ),
              ),
              _QuickAction(
                icon: Icons.shopping_bag_outlined,
                label: 'Charge',
                color: AppColors.blue,
                onTap: () => _pickCategory(
                  context,
                  data,
                  type: OperationType.expense,
                  title: 'Choisir une charge',
                ),
              ),
              _QuickAction(
                icon: Icons.more_horiz,
                label: 'Autre',
                color: AppColors.amber,
                onTap: () => _pickCategory(
                  context,
                  data,
                  title: 'Choisir une catégorie',
                ),
              ),
              _QuickAction(
                icon: Icons.swap_horiz,
                label: 'Transfert',
                color: AppColors.blue,
                onTap: () => _pickCategory(
                  context,
                  data,
                  type: OperationType.transfer,
                  title: 'Choisir un transfert',
                ),
              ),
              _QuickAction(
                icon: Icons.savings_outlined,
                label: 'Épargne',
                color: AppColors.blue,
                onTap: () => _pickCategory(
                  context,
                  data,
                  type: OperationType.savings,
                  title: 'Choisir une épargne',
                ),
              ),
              _QuickAction(
                icon: Icons.volunteer_activism_outlined,
                label: 'Don',
                color: AppColors.amber,
                onTap: () => _pickCategory(
                  context,
                  data,
                  type: OperationType.donation,
                  title: 'Choisir un don',
                ),
              ),
              _QuickAction(
                icon: Icons.event_note_outlined,
                label: 'Planifier',
                color: AppColors.green,
                onTap: () => context.go('/planning'),
              ),
            ],
          ),
          Surface(
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF0FF),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.event_note_outlined,
                    color: AppColors.blue,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Planification',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        plannedCount == 0
                            ? 'Anticipez sans compter dans le solde.'
                            : '$plannedCount échéance(s) · projection ${moneyBase(data, plannedNet)}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => context.go('/planning'),
                  child: const Text('Ouvrir'),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Dernières opérations',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/transactions'),
                child: const Text('Tout voir'),
              ),
            ],
          ),
          if (recent.isEmpty)
            const Surface(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Text(
                  'Aucune opération pour ce mois. Ajoutez votre première opération.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            Surface(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final t in recent.take(6))
                    ListTile(
                      title: Text(data.category(t.categoryId).name),
                      subtitle: Text(
                        '${shortDate(t.date)} · ${data.account(t.accountId).name}',
                      ),
                      trailing: Text(
                        money(
                          t.amount,
                          currency: data.account(t.accountId).currency,
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: data.category(t.categoryId).type.incoming
                              ? AppColors.green
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      onTap: () => _details(context, t),
                    ),
                ],
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => context.go('/more'),
            icon: const Icon(Icons.grid_view_outlined),
            label: const Text('Voir tous les outils'),
          ),
        ],
      ),
    );
  }

  void _details(BuildContext context, TransactionModel transaction) {
    showTransactionDetails(context, ref, data, transaction);
  }

  Future<void> _pickCategory(
    BuildContext context,
    FinanceData data, {
    OperationType? type,
    required String title,
  }) async {
    final selected = await showCategoryPicker(
      context,
      data,
      type: type,
      title: title,
    );
    if (selected != null && context.mounted) {
      await showTransactionEditor(context, categoryId: selected.id);
    }
  }
}

class _MobileMetric extends StatelessWidget {
  const _MobileMetric(this.label, this.value, this.color);
  final String label, value;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(color: Color(0xFFB4C7E0), fontSize: 11),
      ),
      const SizedBox(height: 3),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
    ],
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
