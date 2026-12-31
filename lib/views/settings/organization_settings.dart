import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/finance_controller.dart';
import '../../models/finance_data.dart';
import '../../services/organization_logo_service.dart';
import '../../services/reference_data_service.dart';
import '../widgets/page_widgets.dart';
import '../widgets/record_editor.dart';
import '../widgets/sensitive_action_dialog.dart';

class OrganizationSettings extends ConsumerWidget {
  const OrganizationSettings({required this.data, super.key});
  final FinanceData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final organization = data.settings.organization;
    Future<void> save(OrganizationModel value) => ref
        .read(financeControllerProvider.notifier)
        .mutate((current) => ReferenceDataService.adaptContext(current, value));
    return Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Identité et usage du profil',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          if (organization.logoBase64.isNotEmpty)
            Image.memory(
              base64Decode(organization.logoBase64),
              width: 96,
              height: 96,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(Icons.business, size: 64),
            ),
          Text(
            '${organization.kind.label} · ${organization.name.isEmpty ? 'Nom à préciser' : organization.name}',
          ),
          const SizedBox(height: 8),
          const Text(
            'Le logo et l’identité sont conservés dans le profil et repris dans les rapports PDF. Les catégories dépendent du contexte ; les anciennes écritures ne sont jamais renommées.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton(
                onPressed: () => showRecordEditor(
                  context,
                  title: 'Identité du profil',
                  description: 'Lors d’un changement de contexte, les anciennes catégories sont archivées, pas supprimées. Les opérations, comptes et engagements restent conservés.',
                  fields: [
                    EditorField(
                      'kind',
                      'Usage',
                      kind: FieldKind.choice,
                      initial: organization.kind.name,
                      choices: {
                        for (final kind in ProfileKind.values)
                          kind.name: kind.label,
                      },
                    ),
                    EditorField(
                      'name',
                      'Nom personnel / raison sociale',
                      initial: organization.name,
                      required: false,
                    ),
                    EditorField(
                      'registration',
                      'Identifiant légal / fiscal (facultatif)',
                      initial: organization.registration,
                      required: false,
                    ),
                    EditorField(
                      'address',
                      'Adresse / coordonnées',
                      initial: organization.address,
                      kind: FieldKind.multiline,
                      required: false,
                    ),
                  ],
                  onSave: (values) async {
                    final kind = ProfileKind.values.byName(values['kind']);
                    if (kind != organization.kind) {
                      if (!await confirmSensitiveAction(
                        context,
                        'Changer le contexte du profil ?',
                        'Les anciennes catégories seront archivées et le référentiel ${kind.label} sera proposé. L’historique, les comptes, dettes, projets et pièces restent intacts. Vérifiez ensuite les règles de dons dans Paramètres.',
                        phrase: 'CHANGER',
                      )) {
                        return;
                      }
                    }
                    await save(
                      OrganizationModel(
                        kind: kind,
                        name: values['name'] ?? '',
                        registration: values['registration'] ?? '',
                        address: values['address'] ?? '',
                        logoBase64: organization.logoBase64,
                      ),
                    );
                  },
                ),
                child: const Text('Modifier l’identité / le contexte'),
              ),
              OutlinedButton.icon(
                onPressed: () => perform(context, () async {
                  final logo = await OrganizationLogoService().pick();
                  if (logo != null) {
                    await save(
                      OrganizationModel.fromJson({
                        ...organization.toJson(),
                        'logoBase64': logo,
                      }),
                    );
                  }
                }),
                icon: const Icon(Icons.image_outlined),
                label: const Text('Importer mon logo'),
              ),
              if (organization.logoBase64.isNotEmpty)
                TextButton(
                  onPressed: () => perform(context, () async {
                    if (!await confirmSensitiveAction(
                      context,
                      'Retirer le logo ?',
                      'Le logo sera retiré du profil et des prochains rapports. Les documents déjà exportés restent inchangés.',
                    )) {
                      return;
                    }
                    await save(
                      OrganizationModel.fromJson({
                        ...organization.toJson(),
                        'logoBase64': '',
                      }),
                    );
                  }),
                  child: const Text('Retirer le logo'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
