import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../controllers/finance_controller.dart';
import '../../core/formatters.dart';
import '../../models/finance_data.dart';
import '../../services/finance_service.dart';
import '../widgets/category_picker.dart';
import '../widgets/category_visuals.dart';
import '../widgets/page_widgets.dart';

Future<void> showTransactionEditor(
  BuildContext context, {
  TransactionModel? transaction,
  String? categoryId,
  String? commitmentId,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => TransactionEditor(
    transaction: transaction,
    categoryId: categoryId,
    commitmentId: commitmentId,
  ),
);

class TransactionEditor extends ConsumerStatefulWidget {
  const TransactionEditor({
    this.transaction,
    this.categoryId,
    this.commitmentId,
    super.key,
  });
  final TransactionModel? transaction;
  final String? categoryId, commitmentId;
  @override
  ConsumerState<TransactionEditor> createState() => _TransactionEditorState();
}

class _TransactionEditorState extends ConsumerState<TransactionEditor> {
  final _form = GlobalKey<FormState>();
  late TextEditingController _amount, _note;
  late DateTime _date;
  late String _categoryId, _accountId;
  String? _destinationId, _commitmentId;
  String _payment = 'Espèces',
      _help = '',
      _essential = 'default',
      _fixed = 'default',
      _eligible = 'default';
  String? _error;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    final data = ref.read(financeControllerProvider).requireValue!;
    final t = widget.transaction;
    _amount = TextEditingController();
    _note = TextEditingController(text: t?.note ?? '');
    _date = t?.date ?? DateTime.now();
    _categoryId =
        t?.categoryId ??
        widget.categoryId ??
        data.categories
            .firstWhere(
              (c) => c.type == OperationType.expense && !c.archived,
              orElse: () => data.categories.first,
            )
            .id;
    _accountId =
        t?.accountId ??
        data.accounts
            .firstWhere((a) => !a.isSavings, orElse: () => data.accounts.first)
            .id;
    if (t != null) {
      _amount.text = moneyInput(
        t.amount,
        currency: data.account(_accountId).currency,
      );
    }
    _destinationId = t?.destinationAccountId;
    _commitmentId = t?.commitmentId ?? widget.commitmentId;
    _payment = t?.payment ?? 'Espèces';
    _help = t?.familyHelp ?? '';
    _essential = _override(t?.essentialOverride);
    _fixed = _override(t?.fixedOverride);
    _eligible = _override(t?.titheEligibleOverride);
    _adapt(data);
    _amount.addListener(_refresh);
  }

  String _override(bool? value) => value == null
      ? 'default'
      : value
      ? 'yes'
      : 'no';
  bool? _boolean(String value) => value == 'default' ? null : value == 'yes';
  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  List<CommitmentModel> _contracts(FinanceData data) {
    final c = data.category(_categoryId);
    final type = switch (c.type) {
      OperationType.loan || OperationType.loanRepayment => CommitmentType.loan,
      OperationType.borrowing ||
      OperationType.debtRepayment => CommitmentType.debt,
      OperationType.tontineContribution ||
      OperationType.tontineReceipt => CommitmentType.tontine,
      OperationType.savings => CommitmentType.savingsGoal,
      OperationType.expense => CommitmentType.fixedCharge,
      _ => null,
    };
    return data.commitments
        .where(
          (e) =>
              e.type == type &&
              (c.type.needsCommitment || e.categoryId == c.id),
        )
        .toList();
  }

  void _adapt(FinanceData data) {
    final c = data.category(_categoryId), contracts = _contracts(data);
    if (!contracts.any((e) => e.id == _commitmentId)) {
      _commitmentId = contracts.length == 1 ? contracts.single.id : null;
    }
    if (c.type == OperationType.savings && _destinationId == null) {
      _destinationId = data.accounts
          .where((a) => a.isSavings && a.id != _accountId)
          .firstOrNull
          ?.id;
    }
    if (c.type != OperationType.savings && c.type != OperationType.transfer) {
      _destinationId = null;
    }
  }

  Future<void> _save(FinanceData data) async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final today = DateTime.now();
      if (_date.isAfter(
        DateTime(today.year, today.month, today.day, 23, 59, 59),
      )) {
        throw const FormatException(
          'Le journal contient des opérations réalisées. Utilisez les engagements pour une échéance future.',
        );
      }
      final contract = data.commitments
          .where((c) => c.id == _commitmentId)
          .firstOrNull;
      final t = TransactionModel(
        id: widget.transaction?.id ?? const Uuid().v4(),
        date: DateTime(_date.year, _date.month, _date.day),
        categoryId: _categoryId,
        accountId: _accountId,
        amount: parseMoney(
          _amount.text,
          currency: data.account(_accountId).currency,
        ),
        destinationAccountId: _destinationId,
        commitmentId: _commitmentId,
        party: contract?.name ?? '',
        payment: _payment,
        familyHelp: _help,
        note: _note.text.trim(),
        essentialOverride: _boolean(_essential),
        fixedOverride: _boolean(_fixed),
        titheEligibleOverride: _boolean(_eligible),
      );
      await ref.read(financeControllerProvider.notifier).saveTransaction(t);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString().replaceFirst('FormatException: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(financeControllerProvider).value;
    if (data == null) return const SizedBox.shrink();
    final mobile = MediaQuery.sizeOf(context).width < 700;
    final category = data.category(_categoryId), contracts = _contracts(data);
    final isMove = [
      OperationType.savings,
      OperationType.transfer,
    ].contains(category.type);
    final currency = data.account(_accountId).currency;
    final destination = _destinationId == null
        ? null
        : data.account(_destinationId!);
    var amount = 0;
    try {
      amount = parseMoney(_amount.text, currency: currency);
    } catch (_) {}
    final finance = ref.read(financeServiceProvider);
    final amountBase = finance.amountToBase(data, amount, currency);
    final previousBase =
        widget.transaction != null &&
            sameMonth(widget.transaction!.date, _date) &&
            widget.transaction!.categoryId == category.id
        ? finance.transactionToBase(data, widget.transaction!)
        : 0;
    final budget = finance.budget(data, category.id, _date);
    final spent = finance.spent(data, category.id, _date) - previousBase;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        insetPadding: mobile ? EdgeInsets.zero : null,
        shape: mobile ? const RoundedRectangleBorder() : null,
        titlePadding: mobile ? const EdgeInsets.fromLTRB(20, 20, 20, 8) : null,
        contentPadding: mobile
            ? const EdgeInsets.symmetric(horizontal: 20)
            : null,
        actionsPadding: mobile
            ? const EdgeInsets.fromLTRB(20, 4, 20, 16)
            : null,
        title: Text(
          widget.transaction == null
              ? 'Nouvelle opération'
              : 'Modifier l’opération',
        ),
        content: SizedBox(
          width: mobile ? double.maxFinite : 610,
          child: SingleChildScrollView(
            padding: mobile ? const EdgeInsets.only(bottom: 12) : null,
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  InkWell(
                    onTap: _busy
                        ? null
                        : () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _date,
                              firstDate: DateTime(2000),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null) setState(() => _date = picked);
                          },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date de l’opération',
                        suffixIcon: Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                        ),
                      ),
                      child: Text(shortDate(_date)),
                    ),
                  ),
                  InkWell(
                    onTap: _busy
                        ? null
                        : () async {
                            final selected = await showCategoryPicker(
                              context,
                              data,
                              title: 'Choisir une rubrique',
                            );
                            if (selected != null) {
                              setState(() {
                                _categoryId = selected.id;
                                _adapt(data);
                              });
                            }
                          },
                    borderRadius: BorderRadius.circular(4),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Rubrique',
                        suffixIcon: Icon(Icons.expand_more, size: 20),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            categoryVisual(category).icon,
                            size: 19,
                            color: categoryVisual(category).color,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              category.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  TextFormField(
                    controller: _amount,
                    enabled: !_busy,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Montant',
                      suffixText: currency.symbol,
                      helperText: category.type == OperationType.savings
                          ? 'Négatif pour un retrait de l’épargne vers le compte courant.'
                          : 'Saisi en ${currency.label} · ${data.account(_accountId).name}',
                    ),
                    validator: (v) {
                      try {
                        final n = parseMoney(v ?? '', currency: currency);
                        return n == 0 ||
                                (n < 0 &&
                                    category.type != OperationType.savings)
                            ? 'Indiquez un montant positif non nul.'
                            : null;
                      } catch (_) {
                        return 'Indiquez un montant valide en ${currency.label}.';
                      }
                    },
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _accountId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: isMove
                          ? 'Compte courant / compte de départ'
                          : 'Compte concerné',
                    ),
                    items: data.accounts
                        .map(
                          (a) => DropdownMenuItem(
                            value: a.id,
                            child: Text(
                              '${a.name} · ${a.currency.code}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _busy
                        ? null
                        : (v) => setState(() {
                            _accountId = v!;
                            if (_destinationId == v) _destinationId = null;
                            _adapt(data);
                            _amount.text = '';
                          }),
                  ),
                  if (isMove)
                    DropdownButtonFormField<String>(
                      key: ValueKey(
                        'dest-$_categoryId-$_accountId-$_destinationId',
                      ),
                      initialValue: _destinationId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: category.type == OperationType.savings
                            ? 'Compte épargne'
                            : 'Compte destinataire',
                      ),
                      items: data.accounts
                          .where((a) => a.id != _accountId)
                          .map(
                            (a) => DropdownMenuItem(
                              value: a.id,
                              child: Text(
                                '${a.name} · ${a.currency.code}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: _busy
                          ? null
                          : (v) => setState(() => _destinationId = v),
                      validator: (v) =>
                          v == null ? 'Choisissez le second compte.' : null,
                    ),
                  if (isMove &&
                      destination != null &&
                      destination.currency != currency &&
                      amount != 0)
                    InfoBanner(
                      'Conversion automatique : ${money(amount, currency: currency)} deviennent ${money(finance.convert(data, amount, currency, destination.currency), currency: destination.currency)} sur ${destination.name}.',
                    ),
                  if (category.type.needsCommitment || contracts.isNotEmpty)
                    DropdownButtonFormField<String>(
                      key: ValueKey('contract-$_categoryId-$_commitmentId'),
                      initialValue: _commitmentId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Fiche liée',
                      ),
                      items: contracts
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(
                                c.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: _busy
                          ? null
                          : (v) => setState(() => _commitmentId = v),
                      validator: (v) =>
                          category.type.needsCommitment && v == null
                          ? 'Créez puis choisissez une fiche de prêt, dette ou tontine.'
                          : null,
                    ),
                  if (category.type.needsCommitment && contracts.isEmpty)
                    const InfoBanner(
                      'Créez d’abord la fiche dans Prêts accordés, Dettes ou Tontines, puis revenez enregistrer le mouvement.',
                      warning: true,
                    ),
                  if (category.type.consumption && budget > 0)
                    InfoBanner(
                      'Enveloppe : ${moneyBase(data, budget)}. Déjà utilisé : ${moneyBase(data, spent)}. Reste après cette opération : ${moneyBase(data, budget - spent - amountBase)}.',
                      warning: spent + amountBase > budget,
                    ),
                  if (category.type.consumption &&
                      !(_boolean(_essential) ?? category.essential))
                    const InfoBanner(
                      'Kakeibo : en ai-je vraiment besoin ? Puis-je attendre ou payer moins cher ?',
                    ),
                  if (category.type == OperationType.income) ...[
                    _choice('Éligibilité à la dîme', _eligible, {
                      'default': 'Selon la catégorie',
                      'yes': 'Revenu éligible',
                      'no': 'Revenu exclu',
                    }, (v) => _eligible = v),
                    InfoBanner(
                      (_boolean(_eligible) ?? category.titheEligible)
                          ? 'À réserver pour les dons : ${moneyBase(data, (amountBase * data.settings.rateAt(_date) + 5000) ~/ 10000)}. Aucun paiement ne sera créé.'
                          : 'Ce revenu ne crée pas de réserve de dons.',
                    ),
                  ],
                  if (category.type == OperationType.family)
                    _choice('Type d’aide', _help, {
                      '': 'Non précisé',
                      for (final v in [
                        'Aide mensuelle',
                        'Aide exceptionnelle',
                        'Santé',
                        'Scolarité',
                        'Logement',
                        'Alimentation',
                        'Autre',
                      ])
                        v: v,
                    }, (v) => _help = v),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _openOptions(context, data),
                    icon: const Icon(Icons.tune, size: 18),
                    label: const Text('Options : paiement, note, classement'),
                  ),
                  if (_error != null) InfoBanner(_error!, warning: true),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: _busy ? null : () => _save(data),
            child: Text(_busy ? 'Enregistrement…' : 'Enregistrer'),
          ),
        ],
      ),
    );
  }

  Future<void> _openOptions(BuildContext context, FinanceData data) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              0,
              20,
              MediaQuery.viewInsetsOf(context).bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  Text(
                    'Options de l’opération',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Text(
                    'Facultatif. Ces détails servent aux statistiques et aux rappels.',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                  ),
                  _choice('Moyen de paiement', _payment, {
                    for (final v in {
                      'Carte bancaire',
                      'Virement',
                      'Prélèvement automatique',
                      'Espèces',
                      'Chèque',
                      'Mobile Money',
                      'Orange Money',
                      'MTN MoMo',
                      'Moov Money',
                      'Wave',
                      'Autre',
                      _payment,
                    })
                      v: v,
                  }, (v) => setSheetState(() => _payment = v)),
                  _choice('Priorité', _essential, {
                    'default': 'Selon la catégorie',
                    'yes': 'Essentiel',
                    'no': 'Facultatif',
                  }, (v) => setSheetState(() => _essential = v)),
                  _choice('Nature', _fixed, {
                    'default': 'Selon la catégorie',
                    'yes': 'Fixe',
                    'no': 'Variable / exceptionnel',
                  }, (v) => setSheetState(() => _fixed = v)),
                  TextField(
                    controller: _note,
                    maxLines: 3,
                    maxLength: 2000,
                    decoration: const InputDecoration(
                      labelText: 'Commentaire facultatif',
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: const Text('Terminé'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Widget _choice(
    String label,
    String value,
    Map<String, String> values,
    void Function(String) update,
  ) => DropdownButtonFormField<String>(
    key: ValueKey('$label-$_categoryId'),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: values.entries
        .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
        .toList(),
    onChanged: _busy ? null : (v) => setState(() => update(v!)),
  );
}
