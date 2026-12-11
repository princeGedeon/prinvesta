import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../controllers/finance_controller.dart';
import '../../controllers/import_export_controller.dart';
import '../../controllers/session_controller.dart';
import '../../services/background_sync_service.dart';
import '../../services/profile_reset_service.dart';
import '../widgets/page_widgets.dart';
import '../widgets/sensitive_action_dialog.dart';

class DataSafetySettings extends ConsumerStatefulWidget {
  const DataSafetySettings({super.key});

  @override
  ConsumerState<DataSafetySettings> createState() => _DataSafetySettingsState();
}

class _DataSafetySettingsState extends ConsumerState<DataSafetySettings> {
  bool _busy = false;
  String? _backupPath;

  Future<void> _reset() async {
    final profile = ref.read(sessionControllerProvider).value?.activeProfile;
    if (profile == null || _busy) return;
    setState(() => _busy = true);
    try {
      final confirmed = await confirmSensitiveAction(
        context,
        'Remettre à zéro « ${profile.name} » ?',
        'Les opérations, budgets, projets, planifications, bilans, comptes et catégories personnalisés de ce profil seront remplacés par un suivi vide avec trois comptes à zéro et les catégories standard. Les réglages financiers seront rétablis et les rappels désactivés.\n\nVotre profil, votre mot de passe, votre apparence et les autres profils seront conservés. Une sauvegarde locale chiffrée sera créée AVANT la remise à zéro. Si cette sauvegarde échoue, aucune donnée ne sera effacée. Exportez aussi une copie hors de cet appareil.',
        phrase: 'REINITIALISER',
      );
      if (!confirmed || !mounted) return;
      final imports = ref.read(importExportControllerProvider);
      final monthController = ref.read(selectedMonthProvider.notifier);
      await perform(
        context,
        () async {
          final current = ref.read(financeControllerProvider).requireValue!;
          final clean = const ProfileResetService().cleanData(
            current,
            DateTime.now(),
          );
          final path = await imports.replaceWithSnapshot(
            clean,
            expectedProfileId: profile.id,
          );
          if (mounted) setState(() => _backupPath = path);
          monthController.select(DateTime.now());
          await configureBackgroundSync(false);
        },
        success: 'Le suivi du profil a été remis à zéro. La sauvegarde chiffrée a été conservée.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sauvegarde et remise à zéro',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text(
          'La remise à zéro concerne uniquement le profil ouvert. Deux étapes, une case à cocher et une confirmation écrite sont obligatoires. Aucun paiement bancaire n’est annulé.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : () => context.go('/import-export'),
              icon: const Icon(Icons.save_alt),
              label: const Text('Exporter une sauvegarde'),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _reset,
              icon: const Icon(Icons.restart_alt),
              label: Text(
                _busy ? 'Vérification…' : 'Remettre le profil à zéro',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ),
        if (_backupPath != null) ...[
          const SizedBox(height: 12),
          const Text('Sauvegarde avant remise à zéro :'),
          SelectableText(_backupPath!),
          const Text(
            'Conservez le mot de passe actuel du profil pour restaurer cette sauvegarde.',
          ),
        ],
      ],
    ),
  );
}
