import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_theme.dart';
import '../../controllers/finance_controller.dart';
import '../../core/formatters.dart';
import '../../models/finance_data.dart';
import '../../services/finance_service.dart';
import '../widgets/page_widgets.dart';
import '../widgets/record_editor.dart';

class BudgetsView extends ConsumerStatefulWidget {
  const BudgetsView({super.key});
  @override
  ConsumerState<BudgetsView> createState() => _BudgetsViewState();
}

class _BudgetsViewState extends ConsumerState<BudgetsView> {
  String _query = '';
  bool _onlyDefined = false;
  @override
  Widget build(BuildContext context) => FinanceBody(
    builder: (context, ref, data, month) {
      final service = ref.read(financeServiceProvider);
      final categories = data.categories
          .where(
            (c) =>
                !c.archived &&
                c.type != OperationType.transfer &&
                ![
                  OperationType.tontineReceipt,
                  OperationType.loanRepayment,
                  OperationType.borrowing,
                ].contains(c.type) &&
                c.name.toLowerCase().contains(_query.toLowerCase()) &&
                (!_onlyDefined || service.budget(data, c.id, month) > 0),
          )
          .toList();
      final income = data.budgets
          .where(
            (b) =>
                sameMonth(b.month, month) &&
                data.category(b.categoryId).type == OperationType.income,
          )
          .fold(0, (s, b) => s + b.amount);
      final allocated = data.budgets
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
            'Budget mensuel',
            'Définissez ce que vous prévoyez de recevoir et de dépenser pour le mois sélectionné. Cela ne déplace pas d’argent entre vos comptes.',
            action: OutlinedButton.icon(
              onPressed: () => perform(
                context,
                () => ref
                    .read(financeControllerProvider.notifier)
                    .copyPreviousBudget(month),
                success:
                    'Les budgets manquants ont été repris du mois précédent.',
              ),
              icon: const Icon(Icons.copy_all_outlined),
              label: const Text('Reprendre le mois précédent'),
            ),
          ),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              Metric('Revenus attendus', moneyBase(data, income)),
              Metric('Total prévu hors revenus', moneyBase(data, allocated)),
              Metric(
                'Reste à répartir',
                moneyBase(data, income - allocated),
                color: income - allocated < 0
                    ? AppColors.danger
                    : AppColors.green,
              ),
            ],
          ),
          const InfoBanner(
            'Une « enveloppe » est simplement un budget pour une catégorie. Exemple : prévoyez 50 000 FCFA pour les courses ; après 20 000 FCFA de dépenses notées dans le journal, il reste 30 000 FCFA de budget. Aucun argent n’est bloqué sur votre compte.',
          ),
          if (data.settings.organization.professional)
            const InfoBanner(
              'Entreprise : prévoyez par exemple 1 000 EUR de frais de personnel. Si vous payez 600 EUR et les notez dans le journal, il reste 400 EUR de budget prévu. Ce n’est ni le solde bancaire ni un bulletin de salaire. Utilisez une fiche de charge récurrente pour le suivi et Planification pour la date.',
            ),
          const InfoBanner(
            'Revenus : montant que vous attendez. Dépenses : plafond à ne pas dépasser. Épargne, dons, tontines et dettes : objectif de contribution. Le budget sert de repère ; pour recevoir un rappel ou programmer une opération, utilisez Planification ou une fiche d’engagement.',
          ),
          Wrap(
            spacing: 14,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 330,
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Rechercher une catégorie',
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              FilterChip(
                label: const Text('Budgets déjà définis'),
                selected: _onlyDefined,
                onSelected: (v) => setState(() => _onlyDefined = v),
              ),
            ],
          ),
          if (categories.isEmpty)
            const EmptyState(
              'Aucun budget à afficher',
              'Modifiez la recherche ou affichez toutes les catégories.',
            )
          else
            Surface(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final c in categories)
                    Builder(
                      builder: (context) {
                        final b = service.budget(data, c.id, month),
                            actual = service.spent(data, c.id, month);
                        final exceeded =
                            c.type.consumption && b > 0 && actual > b;
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 7,
                          ),
                          title: Text(c.name),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${c.type == OperationType.income
                                    ? 'Revenu prévu'
                                    : c.type.consumption
                                    ? 'Plafond de dépenses'
                                    : 'Objectif du mois'} : ${b == 0 ? 'Non défini' : moneyBase(data, b)}',
                              ),
                              Text(
                                '${c.type == OperationType.income ? 'Reçu' : 'Réalisé'} : ${moneyBase(data, actual)}${b > 0 ? ' · Reste : ${moneyBase(data, b - actual)}' : ''}',
                                style: TextStyle(
                                  color: exceeded
                                      ? AppColors.danger
                                      : AppColors.muted,
                                ),
                              ),
                              if (b > 0) ...[
                                const SizedBox(height: 8),
                                LinearProgressIndicator(
                                  value: (actual / b).clamp(0, 1).toDouble(),
                                  minHeight: 4,
                                  color: exceeded
                                      ? AppColors.danger
                                      : context.appColors.primary,
                                  backgroundColor: context.appColors.fill,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ],
                            ],
                          ),
                          trailing: const Icon(Icons.edit_outlined, size: 20),
                          onTap: () => showRecordEditor(
                            context,
                            title: c.name,
                            description:
                                'Budget de ${monthLabel(month)}. Ce montant est un repère, pas une opération bancaire. Saisissez 0 pour retirer ce repère.',
                            fields: [
                              EditorField(
                                'amount',
                                '${c.type == OperationType.income
                                    ? 'Revenu attendu'
                                    : c.type.consumption
                                    ? 'Plafond à dépenser'
                                    : 'Objectif à contribuer'} en ${data.settings.defaultCurrency.label}',
                                kind: FieldKind.money,
                                initial: service.baseToDisplay(data, b),
                                currency: data.settings.defaultCurrency,
                              ),
                            ],
                            onSave: (values) async {
                              if ((values['amount'] as int) < 0) {
                                throw const FormatException(
                                  'Le budget doit être positif.',
                                );
                              }
                              await ref
                                  .read(financeControllerProvider.notifier)
                                  .saveBudget(
                                    BudgetModel(
                                      categoryId: c.id,
                                      month: month,
                                      amount: service.displayToBase(
                                        data,
                                        values['amount'] as int,
                                      ),
                                    ),
                                  );
                            },
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
