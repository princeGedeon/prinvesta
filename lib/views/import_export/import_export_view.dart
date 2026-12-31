import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_theme.dart';
import '../../controllers/import_export_controller.dart';
import '../../controllers/finance_controller.dart';
import '../../services/backup_service.dart';
import '../../services/excel_import_service.dart';
import '../widgets/page_widgets.dart';
import '../widgets/record_editor.dart';
import 'export_dialog.dart';

class ImportExportView extends ConsumerStatefulWidget {
  const ImportExportView({super.key});
  @override
  ConsumerState<ImportExportView> createState() => _ImportExportViewState();
}

class _ImportExportViewState extends ConsumerState<ImportExportView> {
  ImportPreview? _preview;
  bool _busy = false;
  String? _message, _error;
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e.toString().replaceFirst('FormatException: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageContent(
    children: [
      const PageHeading(
        'Importer et exporter',
        'Reprendre votre classeur, partager un rapport ou protéger une copie complète.',
      ),
      const InfoBanner(
        'Les fichiers XLSX, CSV et PDF ne sont pas chiffrés. Une sauvegarde .prinvesta est chiffrée et nécessite le mot de passe du profil qui l’a créée.',
        warning: true,
      ),
      if (_busy) const LinearProgressIndicator(),
      if (_message != null) InfoBanner(_message!),
      if (_error != null) InfoBanner(_error!, warning: true),
      Surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Exporter mes données',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Choisissez une période et une devise avant de créer un rapport PDF, Excel ou CSV. La sauvegarde chiffrée conserve toujours le profil complet et ses pièces.',
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final format in ['xlsx', 'csv', 'pdf', 'prinvesta'])
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _run(() async {
                            final data = ref
                                .read(financeControllerProvider)
                                .value;
                            if (data == null) return;
                            final options = format == 'prinvesta'
                                ? null
                                : await showExportDialog(
                                    context,
                                    data: data,
                                    month: ref.read(selectedMonthProvider),
                                    format: format,
                                  );
                            if (format != 'prinvesta' && options == null) {
                              return;
                            }
                            final uri = await ref
                                .read(importExportControllerProvider)
                                .export(format, options: options);
                            if (uri != null && mounted) {
                              setState(
                                () => _message = 'Fichier enregistré : $uri',
                              );
                            }
                          }),
                    icon: Icon(
                      format == 'prinvesta'
                          ? Icons.lock_outline
                          : Icons.file_download_outlined,
                    ),
                    label: Text(
                      format == 'prinvesta'
                          ? 'Sauvegarde chiffrée'
                          : format.toUpperCase(),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      Surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Importer un fichier',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Les classeurs Gestion_Financiere.xlsm et les exports complets de Prinvesta sont reconnus. Aucun code VBA n’est exécuté.',
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                          final preview = await ref
                              .read(importExportControllerProvider)
                              .previewExcel();
                          if (preview != null && mounted) {
                            setState(() => _preview = preview);
                          }
                        }),
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Choisir un Excel XLSX / XLSM'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                          final bytes = await ref
                              .read(importExportControllerProvider)
                              .pick(['prinvesta']);
                          if (bytes == null || !context.mounted) return;
                          await showRecordEditor(
                            context,
                            title: 'Ouvrir la sauvegarde',
                            description: 'Utilisez le mot de passe du profil au moment de la sauvegarde.',
                            fields: [
                              const EditorField(
                                'password',
                                'Mot de passe de la sauvegarde',
                                kind: FieldKind.password,
                              ),
                            ],
                            onSave: (v) async {
                              final data = await BackupService().decode(
                                bytes,
                                v['password'],
                              );
                              if (mounted) {
                                setState(
                                  () => _preview = ImportPreview(
                                    data: data,
                                    warnings: const [
                                      'Restauration complète : le contenu courant sera remplacé après confirmation.',
                                    ],
                                  ),
                                );
                              }
                            },
                          );
                        }),
                  icon: const Icon(Icons.restore),
                  label: const Text('Ouvrir une sauvegarde'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Les nouveaux rapports XLSX filtrés ne sont pas des sauvegardes réimportables. Les anciens XLSX complets avec instantané restent reconnus. Pour une restauration intégrale avec les pièces, choisissez .prinvesta. Les feuilles Excel ne synchronisent pas deux appareils.',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ),
      ),
      if (_preview != null)
        Surface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Text(
                'Aperçu avant import',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  Metric('Opérations', '${_preview!.data.transactions.length}'),
                  Metric('Catégories', '${_preview!.data.categories.length}'),
                  Metric(
                    'Fiches d’engagement',
                    '${_preview!.data.commitments.length}',
                  ),
                  Metric('Pièces', '${_preview!.data.documents.length}'),
                ],
              ),
              for (final warning in _preview!.warnings)
                InfoBanner(warning, warning: true),
              for (final error in _preview!.errors.take(30))
                InfoBanner(error, warning: true),
              if (_preview!.errors.length > 30)
                Text(
                  '${_preview!.errors.length - 30} erreurs supplémentaires. Corrigez le fichier avant de continuer.',
                ),
              const Text(
                'L’import remplace le contenu du profil, il ne fusionne pas les lignes. Cela évite de doubler les opérations lors d’un nouvel import. Une sauvegarde locale chiffrée est créée automatiquement avant le remplacement.',
              ),
              FilledButton.icon(
                onPressed: _busy || _preview!.errors.isNotEmpty
                    ? null
                    : () async {
                        if (!await confirm(
                          context,
                          'Remplacer les données du profil ?',
                          'Une copie chiffrée de l’état actuel sera conservée localement. Les données du fichier sélectionné deviendront les données actives.',
                        )) {
                          return;
                        }
                        await _run(() async {
                          final path = await ref
                              .read(importExportControllerProvider)
                              .replaceWithSnapshot(_preview!.data);
                          if (mounted) {
                            setState(() {
                              _preview = null;
                              _message =
                                  'Import terminé. Copie précédente conservée dans : $path';
                            });
                          }
                        });
                      },
                icon: const Icon(Icons.check),
                label: const Text('Confirmer le remplacement'),
              ),
            ],
          ),
        ),
    ],
  );
}
