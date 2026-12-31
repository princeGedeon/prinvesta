import 'package:material_ui/material_ui.dart';

import '../../controllers/finance_controller.dart';
import '../../core/formatters.dart';
import '../../models/finance_data.dart';
import '../../services/document_service.dart';
import '../transactions/transaction_editor.dart';
import '../widgets/page_widgets.dart';
import '../widgets/sensitive_action_dialog.dart';
import 'document_editor.dart';

class DocumentsView extends StatefulWidget {
  const DocumentsView({super.key});
  @override
  State<DocumentsView> createState() => _DocumentsViewState();
}

class _DocumentsViewState extends State<DocumentsView> {
  String _query = '';
  DocumentKind? _kind;
  bool _selectedMonth = false;

  @override
  Widget build(BuildContext context) => FinanceBody(
    builder: (context, ref, data, month) {
      final documents = data.documents.where((document) {
        final haystack =
            '${document.title} ${document.fileName} ${document.reference} ${document.kind.label} ${_ownerLabel(document, data)}'
                .toLowerCase();
        return haystack.contains(_query.toLowerCase()) &&
            (_kind == null || _kind == document.kind) &&
            (!_selectedMonth || sameMonth(document.date, month));
      }).toList()..sort((a, b) => b.date.compareTo(a.date));
      return PageContent(
        children: [
          PageHeading(
            'Pièces et justificatifs',
            'Factures, reçus, contrats et pièces du personnel : recherchez par titre, référence, bénéficiaire ou élément associé.',
            action: FilledButton.icon(
              icon: const Icon(Icons.upload_file),
              label: const Text('Ajouter une pièce'),
              onPressed: () => perform(context, () async {
                final document = await pickDocument(context, data: data);
                if (document != null) {
                  await ref
                      .read(financeControllerProvider.notifier)
                      .saveDocument(document);
                }
              }),
            ),
          ),
          const InfoBanner(
            'Pièces locales au profil : 5 Mo par fichier, 20 Mo au total. Tous les formats peuvent être conservés comme fichiers, sans exécution. Une copie exportée n’est plus chiffrée par Prinvesta. Les justificatifs sont inclus dans les sauvegardes complètes, pas dans un rapport filtré.',
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Rechercher une pièce',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              FilterChip(
                label: const Text('Mois sélectionné seulement'),
                selected: _selectedMonth,
                onSelected: (value) => setState(() => _selectedMonth = value),
              ),
              for (final kind in DocumentKind.values)
                FilterChip(
                  label: Text(kind.label),
                  selected: _kind == kind,
                  onSelected: (value) =>
                      setState(() => _kind = value ? kind : null),
                ),
            ],
          ),
          Text(
            '${documents.length} pièce(s) · ${(data.documents.fold<int>(0, (sum, d) => sum + d.estimatedSize) / 1048576).toStringAsFixed(1)} Mo utilisés sur 20 Mo',
          ),
          if (documents.isEmpty)
            const EmptyState(
              'Aucune pièce trouvée',
              'Ajoutez une facture, un reçu ou changez les filtres.',
              icon: Icons.folder_open,
            ),
          for (final document in documents)
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    document.title.isEmpty ? document.fileName : document.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    '${document.kind.label} · ${shortDate(document.date)} · ${document.fileName}',
                  ),
                  if (document.reference.isNotEmpty) Text(document.reference),
                  Text(_ownerLabel(document, data)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.save_alt),
                        label: const Text('Exporter le fichier'),
                        onPressed: () => perform(
                          context,
                          () => DocumentService().saveCopy(document),
                        ),
                      ),
                      TextButton(
                        onPressed: () => perform(context, () async {
                          final updated = await pickDocument(
                            context,
                            data: data,
                            existing: document,
                          );
                          if (updated != null) {
                            await ref
                                .read(financeControllerProvider.notifier)
                                .saveDocument(updated);
                          }
                        }),
                        child: const Text('Classer / associer'),
                      ),
                      if (document.owner == DocumentOwner.transaction)
                        TextButton(
                          onPressed: () => showTransactionEditor(
                            context,
                            transaction: data.transactions.firstWhere(
                              (t) => t.id == document.ownerId,
                            ),
                          ),
                          child: const Text('Voir l’opération'),
                        ),
                      TextButton(
                        onPressed: () async {
                          if (!await confirmSensitiveAction(
                            context,
                            'Supprimer ce justificatif ?',
                            'Le fichier sera retiré du profil. L’opération financière et les sauvegardes déjà exportées seront conservées.',
                          )) {
                            return;
                          }
                          if (context.mounted) {
                            await perform(
                              context,
                              () => ref
                                  .read(financeControllerProvider.notifier)
                                  .deleteDocument(document.id),
                            );
                          }
                        },
                        child: const Text('Supprimer'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );

  String _ownerLabel(
    DocumentModel document,
    FinanceData data,
  ) => switch (document.owner) {
    null => 'Archive sans lien',
    DocumentOwner.transaction =>
      'Journal : ${data.transactions.where((t) => t.id == document.ownerId).map((t) => '${data.category(t.categoryId).name} · ${shortDate(t.date)} · ${t.party}').firstOrNull ?? 'Élément absent'}',
    DocumentOwner.commitment =>
      'Fiche : ${data.commitments.where((c) => c.id == document.ownerId).firstOrNull?.name ?? 'Élément absent'}',
    DocumentOwner.plan =>
      'Planification : ${data.plannedOperations.where((p) => p.id == document.ownerId).map((p) => data.category(p.categoryId).name).firstOrNull ?? 'Élément absent'}',
  };
}
