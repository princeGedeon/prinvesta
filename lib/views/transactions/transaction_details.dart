import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_theme.dart';
import '../../controllers/finance_controller.dart';
import '../../core/formatters.dart';
import '../../models/finance_data.dart';
import '../widgets/page_widgets.dart';
import '../widgets/sensitive_action_dialog.dart';
import 'transaction_editor.dart';

Future<void> showTransactionDetails(
  BuildContext context,
  WidgetRef ref,
  FinanceData data,
  TransactionModel transaction,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (sheetContext) {
    final category = data.category(transaction.categoryId);
    final account = data.account(transaction.accountId);
    final commitment = data.commitments
        .where((c) => c.id == transaction.commitmentId)
        .firstOrNull;
    final incoming = category.type.incoming;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${shortDate(transaction.date)} · ${account.name}',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                Text(
                  money(transaction.amount, currency: account.currency),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: incoming
                        ? AppColors.green
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _DetailLine('Type', category.type.label),
            _DetailLine('Compte', '${account.name} · ${account.currency.code}'),
            _DetailLine(
              'Paiement',
              transaction.payment.isEmpty ? 'Non précisé' : transaction.payment,
            ),
            if (commitment != null) _DetailLine('Fiche liée', commitment.name),
            if (transaction.party.trim().isNotEmpty)
              _DetailLine('Personne', transaction.party),
            if (transaction.note.trim().isNotEmpty)
              _DetailLine('Note', transaction.note),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(sheetContext);
                showTransactionEditor(context, transaction: transaction);
              },
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Modifier ou lier à une fiche'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                Navigator.pop(sheetContext);
                if (await confirmSensitiveAction(
                  context,
                  'Supprimer cette opération ?',
                  'Les soldes, budgets et engagements seront recalculés.',
                )) {
                  if (!context.mounted) return;
                  await perform(
                    context,
                    () => ref
                        .read(financeControllerProvider.notifier)
                        .deleteTransaction(transaction.id),
                    success: 'Opération supprimée.',
                  );
                }
              },
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              label: const Text('Supprimer'),
            ),
          ],
        ),
      ),
    );
  },
);

class _DetailLine extends StatelessWidget {
  const _DetailLine(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}
