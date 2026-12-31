import 'package:material_ui/material_ui.dart';

import '../../models/finance_data.dart';
import '../../services/document_service.dart';
import '../widgets/record_editor.dart';

Future<DocumentModel?> pickDocument(
  BuildContext context, {
  FinanceData? data,
  DocumentModel? existing,
  bool allowLink = true,
}) async {
  final picked = existing ?? await DocumentService().pick();
  if (picked == null || !context.mounted) return null;
  DocumentModel? result;
  final links = <String, String>{
    'none': 'Sans lien / archive',
    if (data != null) ...{
      for (final transaction in data.transactions)
        'transaction:${transaction.id}':
            'Journal · ${data.category(transaction.categoryId).name} · ${transaction.date.toIso8601String().substring(0, 10)} · ${transaction.party}',
      for (final item in data.commitments)
        'commitment:${item.id}': 'Fiche · ${item.name}',
      for (final item in data.plannedOperations)
        'plan:${item.id}':
            'Planification · ${data.category(item.categoryId).name}',
    },
  };
  await showRecordEditor(
    context,
    title: existing == null
        ? 'Classer le justificatif'
        : 'Modifier le classement',
    description:
        '${picked.fileName}\nLes pièces sont copiées dans le profil et incluses dans les sauvegardes. Elles ne sont jamais exécutées par Prinvesta.',
    fields: [
      EditorField(
        'title',
        'Titre',
        initial: picked.title.isEmpty ? picked.fileName : picked.title,
      ),
      EditorField(
        'kind',
        'Type de pièce',
        kind: FieldKind.choice,
        initial: picked.kind.name,
        choices: {
          for (final kind in DocumentKind.values) kind.name: kind.label,
        },
      ),
      EditorField(
        'reference',
        'Référence / bénéficiaire / mots-clés',
        initial: picked.reference,
        required: false,
      ),
      EditorField(
        'date',
        'Date de la pièce',
        kind: FieldKind.date,
        initial: picked.date,
      ),
      if (allowLink)
        EditorField(
          'link',
          'Élément associé',
          kind: FieldKind.choice,
          initial: picked.owner == null
              ? 'none'
              : '${picked.owner!.name}:${picked.ownerId}',
          choices: links,
        ),
    ],
    onSave: (values) async {
      final link = values['link'] as String? ?? 'none';
      final separator = link.indexOf(':');
      result = DocumentModel(
        id: picked.id,
        fileName: picked.fileName,
        contentBase64: picked.contentBase64,
        date: values['date'],
        title: values['title'],
        reference: values['reference'] ?? '',
        kind: DocumentKind.values.byName(values['kind']),
        owner: separator < 0
            ? picked.owner
            : DocumentOwner.values.byName(link.substring(0, separator)),
        ownerId: separator < 0 ? picked.ownerId : link.substring(separator + 1),
      );
      if (allowLink && link == 'none') result = result!.link(null, null);
    },
  );
  return result;
}
