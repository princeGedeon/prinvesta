import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/finance_controller.dart';
import '../../models/finance_data.dart';

/// Change la devise d'affichage des totaux sans modifier la devise des comptes.
class CurrencySwitcher extends ConsumerWidget {
  const CurrencySwitcher({required this.data, this.compact = false, super.key});

  final FinanceData data;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = data.settings.defaultCurrency;
    final currentLabel = current == Currency.xof ? current.label : current.code;
    return PopupMenuButton<Currency>(
      tooltip: 'Changer la devise d’affichage',
      onSelected: (currency) async {
        if (currency == current) return;
        try {
          await ref
              .read(financeControllerProvider.notifier)
              .saveSettings(
                SettingsModel.fromJson({
                  ...data.settings.toJson(),
                  'defaultCurrency': currency.code,
                }),
              );
        } catch (error) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  error.toString().replaceFirst('FormatException: ', ''),
                ),
              ),
            );
          }
        }
      },
      itemBuilder: (context) => [
        for (final currency in Currency.values)
          PopupMenuItem(
            value: currency,
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: currency == current
                      ? const Icon(Icons.check, size: 18)
                      : const SizedBox.shrink(),
                ),
                const SizedBox(width: 8),
                Text(currency.description),
              ],
            ),
          ),
      ],
      child: compact
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.currency_exchange,
                    size: 16,
                    color: Color(0xFF64748B),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    currentLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.expand_more,
                    size: 16,
                    color: Color(0xFF64748B),
                  ),
                ],
              ),
            )
          : Chip(
              avatar: const Icon(Icons.currency_exchange, size: 16),
              label: Text('Afficher en $currentLabel'),
              onDeleted: null,
            ),
    );
  }
}
