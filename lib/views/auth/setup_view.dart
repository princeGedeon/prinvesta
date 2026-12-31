import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../controllers/reminder_controller.dart';
import '../../controllers/session_controller.dart';
import '../../core/formatters.dart';
import '../../models/finance_data.dart';
import '../../services/finance_service.dart';
import '../../services/reference_data_service.dart';
import '../widgets/page_widgets.dart';
import '../widgets/prinvesta_logo.dart';

class SetupView extends ConsumerStatefulWidget {
  const SetupView({super.key});
  @override
  ConsumerState<SetupView> createState() => _SetupViewState();
}

class _SetupViewState extends ConsumerState<SetupView> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _password = TextEditingController(),
      _confirmation = TextEditingController();
  final _rate = TextEditingController(text: '10'),
      _arrears = TextEditingController(text: '0');
  final _balances = {
    for (final n in ['Compte bancaire', 'Espèces', 'Épargne'])
      n: TextEditingController(text: '0'),
  };
  final _currencies = {
    for (final n in ['Compte bancaire', 'Espèces', 'Épargne']) n: Currency.eur,
  };
  Currency _defaultCurrency = Currency.eur;
  ProfileKind _kind = ProfileKind.personal;
  DateTime _start = monthOf(DateTime.now());
  int _step = 0, _day = 5, _hour = 19;
  bool _tithe = true,
      _carry = true,
      _notifications = false,
      _daily = false,
      _busy = false,
      _understood = false,
      _biometric = false,
      _biometricAvailable = false;
  List<BiometricType> _biometricTypes = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    final service = ref.read(biometricServiceProvider);
    final available = await service.isAvailable();
    final types = available
        ? await service.availableTypes()
        : const <BiometricType>[];
    if (mounted) {
      setState(() {
        _biometricAvailable = available;
        _biometricTypes = types;
      });
    }
  }

  String get _biometricLabel {
    final hasFace = _biometricTypes.contains(BiometricType.face);
    final hasFingerprint = _biometricTypes.contains(BiometricType.fingerprint);
    if (hasFace && hasFingerprint) return 'l’empreinte ou le visage';
    if (hasFace) return 'le visage';
    return 'l’empreinte';
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _password,
      _confirmation,
      _rate,
      _arrears,
      ..._balances.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _next() async {
    if (!_form.currentState!.validate()) return;
    if (_step < 3) {
      setState(() {
        _step++;
        _error = null;
      });
      return;
    }
    if (!_understood) {
      setState(
        () => _error = 'Confirmez que vous avez compris le fonctionnement du mot de passe.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      var notifications = _notifications;
      if (notifications) {
        notifications = await ref
            .read(notificationServiceProvider)
            .requestPermission();
      }
      final rateSettings = SettingsModel(startDate: _start);
      final arrearsBase = const FinanceService().amountToBase(
        FinanceData(settings: rateSettings),
        parseMoney(_arrears.text, currency: _defaultCurrency),
        _defaultCurrency,
      );
      final settings = SettingsModel(
        organization: OrganizationModel(kind: _kind, name: _name.text.trim()),
        startDate: _start,
        titheRules: [
          TitheRule(
            from: _start,
            basisPoints: _tithe && _kind == ProfileKind.personal
                ? (double.parse(_rate.text.replaceAll(',', '.')) * 100).round()
                : 0,
          ),
        ],
        openingDonationDue: arrearsBase,
        defaultCurrency: _defaultCurrency,
        carryDonations: _carry,
        notificationsEnabled: notifications,
        reminderDay: _day,
        reminderHour: _hour,
        dailyReminder: _daily,
      );
      final data = ReferenceDataService.initial(
        settings: settings,
        balances: _balances.map(
          (k, v) => MapEntry(k, parseMoney(v.text, currency: _currencies[k]!)),
        ),
        currencies: Map.of(_currencies),
      );
      await ref
          .read(sessionControllerProvider.notifier)
          .create(_name.text, _password.text, data);
      if (_biometric) {
        await ref
            .read(sessionControllerProvider.notifier)
            .setBiometricEnabled(true);
      }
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const PrinvestaLogo(markSize: 26, textSize: 18),
      leading: IconButton(
        onPressed: _busy ? null : () => context.go('/unlock'),
        icon: const Icon(Icons.close),
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            LinearProgressIndicator(
              value: (_step + 1) / 4,
              minHeight: 5,
              borderRadius: BorderRadius.circular(5),
            ),
            const SizedBox(height: 26),
            Text(
              [
                'Votre espace privé',
                'Votre point de départ',
                'Votre dîme et vos dons',
                'Vos rappels',
              ][_step],
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Étape ${_step + 1} sur 4. Vous pourrez ajuster les règles dans les paramètres.',
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 24),
            Form(
              key: _form,
              child: Surface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 18,
                  children: _fields(),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              InfoBanner(_error!, warning: true),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                if (_step > 0)
                  TextButton(
                    onPressed: _busy ? null : () => setState(() => _step--),
                    child: const Text('Précédent'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: _busy ? null : _next,
                  child: Text(
                    _busy
                        ? 'Création et chiffrement…'
                        : _step == 3
                        ? 'Créer mon espace'
                        : 'Continuer',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  List<Widget> _fields() => switch (_step) {
    0 => [
      DropdownButtonFormField<ProfileKind>(
        initialValue: _kind,
        decoration: const InputDecoration(labelText: 'Type de profil'),
        items: [
          for (final kind in ProfileKind.values)
            DropdownMenuItem(value: kind, child: Text(kind.label)),
        ],
        onChanged: _busy
            ? null
            : (kind) => setState(() {
                _kind = kind!;
                _tithe = _kind == ProfileKind.personal;
              }),
      ),
      TextFormField(
        controller: _name,
        decoration: const InputDecoration(
          labelText: 'Comment souhaitez-vous nommer ce profil ?',
        ),
        maxLength: 60,
        validator: (v) => v!.trim().isEmpty ? 'Indiquez un nom.' : null,
      ),
      TextFormField(
        controller: _password,
        obscureText: true,
        decoration: const InputDecoration(
          labelText: 'Mot de passe (10 caractères minimum)',
        ),
        validator: (v) =>
            v!.length < 10 ? 'Utilisez au moins 10 caractères.' : null,
      ),
      TextFormField(
        controller: _confirmation,
        obscureText: true,
        decoration: const InputDecoration(
          labelText: 'Confirmer le mot de passe',
        ),
        validator: (v) =>
            v != _password.text ? 'Les mots de passe diffèrent.' : null,
      ),
      const InfoBanner(
        'Le contenu financier est chiffré avant son enregistrement dans SQLite. Le nom du profil reste visible sur l’écran de connexion.',
      ),
    ],
    1 => [
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Premier mois de suivi'),
        subtitle: Text(monthLabel(_start)),
        trailing: const Icon(Icons.calendar_month),
        onTap: () async {
          final date = await showDatePicker(
            context: context,
            initialDate: _start,
            firstDate: DateTime(2000),
            lastDate: DateTime.now(),
          );
          if (date != null) setState(() => _start = monthOf(date));
        },
      ),
      DropdownButtonFormField<Currency>(
        initialValue: _defaultCurrency,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Devise principale'),
        items: Currency.values
            .map(
              (c) => DropdownMenuItem(
                value: c,
                child: Text('${c.label} · ${c.code}'),
              ),
            )
            .toList(),
        onChanged: (v) => setState(() {
          final previous = _defaultCurrency;
          _defaultCurrency = v ?? Currency.eur;
          for (final key in _currencies.keys) {
            if (_currencies[key] == previous) {
              _currencies[key] = _defaultCurrency;
            }
          }
        }),
      ),
      const Text(
        'Elle sert de devise par défaut aux comptes et à l’affichage des totaux. Chaque compte peut ensuite utiliser sa propre devise.',
      ),
      const Text(
        'Quels étaient vos soldes à la fin de la veille du premier mois de suivi ? Laissez 0 si le compte est vide. Vous pourrez ajouter d’autres comptes bancaires (SG, Boursorama…) dans Comptes.',
      ),
      for (final entry in _balances.entries)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(entry.key, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: entry.value,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Solde de départ',
                      suffixText: _currencies[entry.key]!.symbol,
                    ),
                    validator: (v) => _validMoney(v, _currencies[entry.key]!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<Currency>(
                    initialValue: _currencies[entry.key],
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Devise'),
                    items: Currency.values
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text(
                              '${c.label} · ${c.code}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(
                      () => _currencies[entry.key] = v ?? _defaultCurrency,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
    ],
    2 =>
      _kind == ProfileKind.business
          ? [
              const InfoBanner(
                'Entreprise : recettes clients, fournisseurs, personnel, fonctionnement et projets. Les charges fixes, dettes, créances et réserves restent disponibles. Aucun calcul automatique de dîme, paie légale ou déclaration fiscale n’est activé.',
              ),
            ]
          : [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _tithe,
                onChanged: (v) => setState(() => _tithe = v),
                title: const Text('Activer le calcul de la dîme et des dons'),
              ),
              if (_tithe)
                TextFormField(
                  controller: _rate,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Quel taux souhaitez-vous réserver ?',
                    suffixText: '%',
                  ),
                  validator: (v) {
                    final n = double.tryParse(v!.replaceAll(',', '.'));
                    return n == null || n < 0 || n > 100
                        ? 'Choisissez un taux entre 0 et 100 %.'
                        : null;
                  },
                ),
              const Text(
                'Par défaut, les revenus gagnés sont éligibles. Les cadeaux et remboursements de frais sont exclus. Vous pourrez adapter chaque catégorie et chaque revenu.',
              ),
              TextFormField(
                controller: _arrears,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Montant antérieur restant à donner',
                  suffixText: _defaultCurrency.symbol,
                ),
                validator: (v) {
                  final error = _validMoney(v, _defaultCurrency);
                  if (error != null) return error;
                  return parseMoney(v!, currency: _defaultCurrency) < 0
                      ? 'Le montant doit être positif.'
                      : null;
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _carry,
                onChanged: (v) => setState(() => _carry = v),
                title: const Text(
                  'Reporter les restes et les avances d’un mois à l’autre',
                ),
              ),
              DropdownButtonFormField<int>(
                initialValue: _day,
                decoration: const InputDecoration(
                  labelText:
                      'Quel jour souhaitez-vous recevoir le rappel mensuel ?',
                ),
                items: List.generate(
                  31,
                  (i) => DropdownMenuItem(
                    value: i + 1,
                    child: Text('Le ${i + 1} du mois'),
                  ),
                ),
                onChanged: (v) => _day = v!,
              ),
            ],
    _ => [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: _notifications,
        onChanged: (v) => setState(() => _notifications = v),
        title: const Text('Autoriser les notifications système'),
        subtitle: const Text(
          'Aucun montant ni nom de bénéficiaire ne sera affiché. Android demandera votre autorisation.',
        ),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: _daily,
        onChanged: (v) => setState(() => _daily = v),
        title: const Text('Me rappeler de remplir le journal chaque jour'),
      ),
      if (_biometricAvailable)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _biometric,
          onChanged: (v) => setState(() => _biometric = v),
          title: Text('Déverrouiller avec $_biometricLabel'),
          subtitle: const Text(
            'Le mot de passe reste disponible en secours. Vous pourrez modifier ce choix dans les paramètres.',
          ),
        ),
      DropdownButtonFormField<int>(
        initialValue: _hour,
        decoration: const InputDecoration(
          labelText: 'Heure préférée des rappels',
        ),
        items: List.generate(
          24,
          (i) => DropdownMenuItem(
            value: i,
            child: Text('${i.toString().padLeft(2, '0')}:00'),
          ),
        ),
        onChanged: (v) => _hour = v!,
      ),
      const Text(
        'Les échéances de vos charges, tontines, dettes et objectifs seront suivies dès que vous aurez créé leurs fiches. Aucun paiement ne sera exécuté automatiquement.',
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        value: _understood,
        onChanged: (v) => setState(() => _understood = v!),
        title: const Text(
          'Je conserve mon mot de passe. Sans lui, mes données et mes sauvegardes ne pourront pas être récupérées.',
        ),
      ),
    ],
  };
  String? _validMoney(String? value, [Currency currency = Currency.xof]) {
    try {
      parseMoney(value ?? '', currency: currency);
      return null;
    } catch (_) {
      return 'Indiquez un montant valide en ${currency.label}.';
    }
  }
}
