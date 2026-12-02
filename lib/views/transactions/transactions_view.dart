import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_theme.dart';
import '../../controllers/finance_controller.dart';
import '../../core/formatters.dart';
import '../../models/finance_data.dart';
import '../widgets/page_widgets.dart';
import 'transaction_editor.dart';

class TransactionsView extends ConsumerStatefulWidget {
  const TransactionsView({super.key});
  @override
  ConsumerState<TransactionsView> createState() => _TransactionsViewState();
}

class _TransactionsViewState extends ConsumerState<TransactionsView> {
  String _query = '';
  OperationType? _type;
  bool _allMonths = false;
  int _limit = 50;
  @override
  Widget build(BuildContext context) => FinanceBody(
    builder: (context, ref, data, month) {
      final rows = data.transactions.where((t) {
        final c = data.category(t.categoryId);
        return (_allMonths || sameMonth(t.date, month)) &&
            (_type == null || c.type == _type) &&
            '${c.name} ${t.party} ${t.note} ${t.amount}'.toLowerCase().contains(
              _query.toLowerCase(),
            );
      }).toList()..sort((a, b) => b.date.compareTo(a.date));
      return PageContent(
        children: [
          PageHeading(
            'Journal',
            'Toutes les entrées, sorties et mouvements entre comptes.',
            action: FilledButton.icon(
              onPressed: () => showTransactionEditor(context),
              icon: const Icon(Icons.add),
              label: const Text('Ajouter une opération'),
            ),
          ),
          Surface(
            child: Wrap(
              spacing: 16,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 300,
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Catégorie, personne, montant…',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setState(() {
                      _query = v;
                      _limit = 50;
                    }),
                  ),
                ),
                SizedBox(
                  width: 220,
                  child: DropdownButtonFormField<OperationType>(
                    initialValue: _type,
                    decoration: const InputDecoration(
                      labelText: 'Type d’opération',
                    ),
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem<OperationType>(
                        value: null,
                        child: Text('Tous les types'),
                      ),
                      ...OperationType.values.map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(t.label, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _type = v),
                  ),
                ),
                FilterChip(
                  label: const Text('Tous les mois'),
                  selected: _allMonths,
                  onSelected: (v) => setState(() => _allMonths = v),
                ),
                Text(
                  '${rows.length} opération(s)',
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
          if (rows.isEmpty)
            EmptyState(
              'Aucune opération trouvée',
              'Ajoutez votre première opération ou modifiez les filtres.',
              action: OutlinedButton(
                onPressed: () => showTransactionEditor(context),
                child: const Text('Enregistrer une opération'),
              ),
            )
          else
            Surface(
              padding: EdgeInsets.zero,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 750)
                    return Column(
                      children: [
                        for (final t in rows.take(_limit))
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            title: Text(data.category(t.categoryId).name),
                            subtitle: Text(
                              '${shortDate(t.date)}${t.party.isEmpty ? '' : ' • ${t.party}'}',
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
                                    : AppColors.ink,
                              ),
                            ),
                            onTap: () => _actions(context, ref, data, t),
                          ),
                      ],
                    );
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      showCheckboxColumn: false,
                      columns: const [
                        DataColumn(label: Text('Date')),
                        DataColumn(label: Text('Catégorie')),
                        DataColumn(label: Text('Compte')),
                        DataColumn(label: Text('Montant'), numeric: true),
                        DataColumn(label: Text('Personne / fiche')),
                        DataColumn(label: Text('Paiement')),
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: rows
                          .take(_limit)
                          .map(
                            (t) => DataRow(
                              onSelectChanged: (_) => showTransactionEditor(
                                context,
                                transaction: t,
                              ),
                              cells: [
                                DataCell(Text(shortDate(t.date))),
                                DataCell(
                                  SizedBox(
                                    width: 240,
                                    child: Text(
                                      data.category(t.categoryId).name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  SizedBox(
                                    width: 175,
                                    child: Text(
                                      '${data.account(t.accountId).name} · ${data.account(t.accountId).currency.code}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    money(
                                      t.amount,
                                      currency: data
                                          .account(t.accountId)
                                          .currency,
                                    ),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color:
                                          data
                                              .category(t.categoryId)
                                              .type
                                              .incoming
                                          ? AppColors.green
                                          : AppColors.ink,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  SizedBox(
                                    width: 140,
                                    child: Text(
                                      t.party,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                DataCell(Text(t.payment)),
                                DataCell(
                                  Row(
                                    children: [
                                      IconButton(
                                        tooltip: 'Modifier',
                                        onPressed: () => showTransactionEditor(
                                          context,
                                          transaction: t,
                                        ),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 19,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Supprimer',
                                        onPressed: () =>
                                            _delete(context, ref, t),
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 19,
                                          color: AppColors.danger,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  );
                },
              ),
            ),
          if (rows.length > _limit)
            OutlinedButton(
              onPressed: () => setState(() => _limit += 50),
              child: const Text('Afficher 50 opérations supplémentaires'),
            ),
        ],
      );
    },
  );
  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    TransactionModel t,
  ) async {
    if (await confirm(
      context,
      'Supprimer cette opération ?',
      'Les soldes, budgets et engagements seront recalculés.',
    )) {
      if (context.mounted)
        await perform(
          context,
          () => ref
              .read(financeControllerProvider.notifier)
              .deleteTransaction(t.id),
          success: 'Opération supprimée.',
        );
    }
  }

  Future<void> _actions(
    BuildContext context,
    WidgetRef ref,
    FinanceData data,
    TransactionModel t,
  ) => showModalBottomSheet<void>(
    context: context,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(data.category(t.categoryId).name),
            subtitle: Text(t.note),
          ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Modifier'),
            onTap: () {
              Navigator.pop(c);
              showTransactionEditor(context, transaction: t);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: AppColors.danger),
            title: const Text('Supprimer'),
            onTap: () {
              Navigator.pop(c);
              _delete(context, ref, t);
            },
          ),
        ],
      ),
    ),
  );
}
