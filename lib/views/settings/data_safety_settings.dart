import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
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
  Widget build(BuildContext context) {
    final palette = context.appColors;
    return SectionCard(
      title: 'Sauvegarde et remise à zéro',
      subtitle: 'Export complet ou nouveau départ pour ce profil.',
      icon: Icons.backup_outlined,
      accent: const Color(0xFFB91C1C),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : () => context.go('/import-export'),
                icon: const Icon(Icons.save_alt, size: 18),
                label: const Text('Exporter une sauvegarde'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : _reset,
                icon: const Icon(Icons.restart_alt, size: 18),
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
            Text(
              'Sauvegarde avant remise à zéro :',
              style: TextStyle(fontSize: 12, color: palette.muted),
            ),
            SelectableText(_backupPath!),
          ],
        ],
      ),
    );
  }
}
