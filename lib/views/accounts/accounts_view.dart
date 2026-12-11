import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/app_theme.dart';
import '../../controllers/finance_controller.dart';
import '../../core/formatters.dart';
import '../../models/finance_data.dart';
import '../../services/finance_service.dart';
import '../widgets/page_widgets.dart';
import '../widgets/record_editor.dart';

const _banks = [
  'Banque principale',
  'Société Générale (SG)',
  'Boursorama (Bourso)',
  'BNP Paribas',
  'Crédit Agricole',
  'Revolut',
  'N26',
  'Mobile Money',
  'Orange Money',
  'MTN MoMo',
  'Moov Money',
  'Wave',
  'Espèces',
  'Épargne interne',
  'Autre banque',
];

class AccountsView extends ConsumerWidget {
  const AccountsView({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => FinanceBody(
    builder: (context, ref, data, month) {
      final service = ref.read(financeServiceProvider);
      final total = data.accounts.fold(
        0,
        (s, a) =>
            s +
            service.accountBalanceToBase(data, a, service.endOfMonth(month)),
      );
      final currencies = data.accounts.map((a) => a.currency).toSet();
      return PageContent(
        children: [
          PageHeading(
            'Mes comptes',
            'Plusieurs comptes bancaires, espèces et épargne, chacun dans sa devise. Les transferts ne sont jamais comptés deux fois.',
            action: FilledButton.icon(
              onPressed: () => _edit(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('Ajouter un compte'),
            ),
          ),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              Metric(
                'Comptes suivis',
                '${data.accounts.length}',
                detail:
                    '${data.accounts.where((a) => !a.isSavings).length} compte(s) courant(s)',
              ),
              Metric(
                'Patrimoine sur comptes',
                moneyBase(data, total),
                detail:
                    'Équivalent en ${data.settings.defaultCurrency.label} au ${shortDate(service.endOfMonth(month))}',
                color: context.appColors.primary,
              ),
              Metric(
                'Devises utilisées',
                currencies.map((c) => c.code).join(' · '),
                detail: 'FCFA, euro et dollar',
                color: AppColors.green,
              ),
            ],
          ),
          InfoBanner(
            'Un relevé est un solde en fin de journée. Les montants restent dans la devise du compte ; les totaux sont affichés en ${data.settings.defaultCurrency.label} avec les taux définis dans les paramètres.',
          ),
          for (final a in data.accounts)
            _AccountCard(
              account: a,
              balance: service.accountBalance(
                data,
                a,
                service.endOfMonth(month),
              ),
              baseDisplay: a.currency == data.settings.defaultCurrency
                  ? null
                  : '≈ ${moneyBase(data, service.accountBalanceToBase(data, a, service.endOfMonth(month)))}',
              onEdit: () => _edit(context, ref, existing: a),
            ),
        ],
      );
    },
  );

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, {
    AccountModel? existing,
  }) {
    final data = ref.read(financeControllerProvider).requireValue!;
    final currency = existing?.currency ?? data.settings.defaultCurrency;
    final banks = {
      for (final bank in _banks) bank: bank,
      if (existing != null &&
          existing.bank.isNotEmpty &&
          !_banks.contains(existing.bank))
        existing.bank: existing.bank,
    };
    return showRecordEditor(
      context,
      title: existing == null ? 'Nouveau compte' : 'Modifier le compte',
      description: 'Choisissez un établissement ou saisissez le vôtre. Un compte Mobile Money est possible, mais aucun compte n’est imposé par défaut.',
      fields: [
        EditorField(
          'name',
          'Nom du compte',
          initial: existing?.name ?? '',
          help: 'Exemple : Compte courant SG, Livret Boursorama, Mobile Money.',
        ),
        EditorField(
          'bank',
          'Banque / établissement',
          kind: FieldKind.choice,
          initial: existing?.bank.isNotEmpty == true
              ? existing!.bank
              : _banks.first,
          choices: banks,
        ),
        EditorField(
          'bankCustom',
          'Nom personnalisé (facultatif)',
          required: false,
          initial: '',
          help: 'Prioritaire sur la liste. Ex. : Nourso, caisse locale, autre opérateur.',
        ),
        EditorField(
          'currency',
          'Devise du compte',
          kind: FieldKind.choice,
          initial: currency.code,
          choices: {for (final c in Currency.values) c.code: c.description},
        ),
        EditorField(
          'balance',
          'Solde du relevé',
          kind: FieldKind.decimal,
          initial: existing == null
              ? 0.0
              : existing.openingBalance / currency.factor,
          help: 'Dans la devise sélectionnée. Exemple : 1 250,50.',
        ),
        EditorField(
          'date',
          'Date du relevé (fin de journée)',
          kind: FieldKind.date,
          initial: existing?.openingDate ?? DateTime.now(),
        ),
        EditorField(
          'savings',
          'Compte épargne / argent réservé',
          kind: FieldKind.toggle,
          initial: existing?.isSavings ?? false,
        ),
      ],
      onSave: (v) {
        final accountCurrency = Currency.fromCode(v['currency'] as String?);
        final major = v['balance'] as double? ?? 0;
        final customBank = (v['bankCustom'] as String? ?? '').trim();
        final selectedBank = v['bank'] as String? ?? '';
        return ref
            .read(financeControllerProvider.notifier)
            .saveAccount(
              AccountModel(
                id: existing?.id ?? const Uuid().v4(),
                name: v['name'],
                bank: customBank.isNotEmpty ? customBank : selectedBank,
                currency: accountCurrency,
                openingBalance: (major * accountCurrency.factor).round(),
                openingDate: v['date'],
                isSavings: v['savings'],
              ),
            );
      },
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.account,
    required this.balance,
    required this.baseDisplay,
    required this.onEdit,
  });
  final AccountModel account;
  final int balance;
  final String? baseDisplay;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final bank = account.bank.isEmpty ? 'Compte manuel' : account.bank;
    return Surface(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 20,
        runSpacing: 16,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _bankColors(context, bank),
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    _initials(bank),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      letterSpacing: .3,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        account.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(width: 8),
                      _CurrencyChip(currency: account.currency),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$bank · ${account.isSavings ? 'Épargne' : 'Compte courant'}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    'Relevé du ${shortDate(account.openingDate)}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    money(balance, currency: account.currency),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  if (baseDisplay != null)
                    Text(
                      baseDisplay!,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              IconButton(
                tooltip: 'Modifier le compte',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Color> _bankColors(BuildContext context, String bank) {
    if (bank.contains('Société Générale')) {
      return const [Color(0xFFE30613), Color(0xFF8A0010)];
    }
    if (bank.contains('Boursorama')) {
      return const [Color(0xFFF27A00), Color(0xFFB34E00)];
    }
    if (bank.contains('BNP')) {
      return const [Color(0xFF00915A), Color(0xFF005C3A)];
    }
    if (bank.contains('Crédit Agricole')) {
      return const [Color(0xFF007A4D), Color(0xFF004E32)];
    }
    if (bank.contains('Revolut')) {
      return const [Color(0xFF111827), Color(0xFF374151)];
    }
    if (bank.contains('N26')) {
      return const [Color(0xFF1F2937), Color(0xFF4B5563)];
    }
    if (bank.contains('Orange Money') || bank.contains('Mobile Money')) {
      return const [Color(0xFFFF7900), Color(0xFFB34E00)];
    }
    if (bank.contains('MTN')) {
      return const [Color(0xFFC79A00), Color(0xFF7A5A00)];
    }
    if (bank.contains('Moov')) {
      return const [Color(0xFF0072CE), Color(0xFF004C8C)];
    }
    if (bank.contains('Wave')) {
      return const [Color(0xFF0E7490), Color(0xFF075985)];
    }
    return account.isSavings
        ? const [Color(0xFF24745E), Color(0xFF49A98C)]
        : [context.appColors.primary, context.appColors.secondary];
  }

  String _initials(String value) {
    final words = value
        .replaceAll(RegExp(r'[()]'), ' ')
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    }
    return words.isEmpty ? 'P' : words.first[0].toUpperCase();
  }
}

class _CurrencyChip extends StatelessWidget {
  const _CurrencyChip({required this.currency});
  final Currency currency;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: context.appColors.fill,
      border: Border.all(color: context.appColors.line),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      currency.code,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: context.appColors.ink,
      ),
    ),
  );
}
