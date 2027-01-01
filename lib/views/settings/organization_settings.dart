import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_theme.dart';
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
    final palette = context.appColors;
    Future<void> save(OrganizationModel value) => ref
        .read(financeControllerProvider.notifier)
        .mutate((current) => ReferenceDataService.adaptContext(current, value));
    return SectionCard(
      title: 'Identité du profil',
      subtitle: 'Logo et nom repris dans les rapports PDF.',
      icon: Icons.business_center_outlined,
      accent: const Color(0xFF2F6B7A),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (organization.logoBase64.isNotEmpty)
                Container(
                  width: 76,
                  height: 76,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: palette.fill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.line),
                  ),
                  child: Image.memory(
                    base64Decode(organization.logoBase64),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        Icon(Icons.business, size: 44, color: palette.primary),
                  ),
                )
              else
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: palette.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    organization.professional
                        ? Icons.business_center_outlined
                        : Icons.person_outline,
                    color: palette.primary,
                    size: 28,
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      organization.name.isEmpty
                          ? 'Nom à préciser'
                          : organization.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      organization.registration.isEmpty
                          ? '${organization.kind.label} · sans identifiant fiscal'
                          : '${organization.kind.label} · ${organization.registration}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: palette.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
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
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Identité / contexte'),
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
                icon: const Icon(Icons.image_outlined, size: 18),
                label: const Text('Importer un logo'),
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
