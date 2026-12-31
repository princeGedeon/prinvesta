import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:prinvesta/models/finance_data.dart';
import 'package:prinvesta/services/document_service.dart';
import 'package:prinvesta/services/reference_data_service.dart';

import '../helpers/fixtures.dart';

DocumentModel doc(
  FinanceData data, {
  String id = 'doc-1',
  String fileName = 'facture-2026.pdf',
  String content = 'facture',
  DocumentOwner? owner,
  String? ownerId,
}) => DocumentModel(
  id: id,
  fileName: fileName,
  contentBase64: base64Encode(utf8.encode(content)),
  date: DateTime(2026, 1, 10),
  title: 'Facture fournisseur',
  reference: 'Fournisseur Alpha · REF-42',
  kind: DocumentKind.invoice,
  owner: owner,
  ownerId: ownerId,
);

void main() {
  test('une pièce liée à une opération valide le profil', () {
    final base = fixture();
    final transaction = operation(base, 'op-1', OperationType.expense, 10000);
    final data = base.copyWith(
      transactions: [transaction],
      documents: [
        doc(base, owner: DocumentOwner.transaction, ownerId: transaction.id),
      ],
    );
    expect(() => DocumentService.validate(data), returnsNormally);
  });

  test('une pièce orpheline ou un lien cassé est refusé', () {
    final base = fixture();
    expect(
      () => DocumentService.validate(
        base.copyWith(
          documents: [
            doc(base, owner: DocumentOwner.transaction, ownerId: 'absent'),
          ],
        ),
      ),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => DocumentService.validate(
        base.copyWith(documents: [doc(base, ownerId: 'sans-type')]),
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('les noms dangereux sont neutralisés et les doublons refusés', () {
    expect(
      DocumentService.safeName(r'..\secret/../../facture?.pdf'),
      'facture_.pdf',
    );
    expect(DocumentService.safeName(''), 'document.bin');
    final base = fixture();
    final linked = doc(base, owner: null);
    expect(
      () =>
          DocumentService.validate(base.copyWith(documents: [linked, linked])),
      throwsA(isA<FormatException>()),
    );
  });

  test('le contenu et les limites de taille sont contrôlés', () {
    final base = fixture();
    expect(
      () => DocumentService.validate(
        base.copyWith(documents: [doc(base, content: '')]),
      ),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => DocumentService.validate(
        base.copyWith(documents: [doc(base, fileName: '../evasion.pdf')]),
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('identité, logo et pièces survivent à un aller-retour JSON', () {
    final base = fixture();
    final org = const OrganizationModel(
      kind: ProfileKind.business,
      name: 'ACME SARL',
      registration: 'RCCM 123',
      address: 'Cotonou',
      logoBase64: 'aGVsbG8=',
    );
    final data = base.copyWith(
      settings: SettingsModel.fromJson({
        ...base.settings.toJson(),
        'organization': org.toJson(),
      }),
      documents: [doc(base)],
    );
    final restored = FinanceData.fromJson(data.toJson());
    expect(restored.settings.organization.kind, ProfileKind.business);
    expect(restored.settings.organization.name, 'ACME SARL');
    expect(restored.settings.organization.logoBase64, 'aGVsbG8=');
    expect(restored.documents.single.title, 'Facture fournisseur');
    expect(restored.documents.single.reference, contains('Alpha'));
    expect(restored.documents.single.kind, DocumentKind.invoice);
  });

  test(
    'changer de contexte archive les catégories sans perdre les données',
    () {
      final base = fixture();
      final transaction = operation(base, 'op-1', OperationType.expense, 10000);
      final withData = base.copyWith(
        transactions: [transaction],
        documents: [
          doc(base, owner: DocumentOwner.transaction, ownerId: 'op-1'),
        ],
      );
      final business = ReferenceDataService.adaptContext(
        withData,
        const OrganizationModel(kind: ProfileKind.business, name: 'ACME'),
      );
      final activeNames = business.categories
          .where((c) => !c.archived)
          .map((c) => c.name);
      expect(activeNames, contains('Salaires et indemnités'));
      expect(activeNames, contains('Achats fournisseurs'));
      expect(business.categories.any((c) => c.archived), isTrue);
      expect(business.transactions.single.id, 'op-1');
      expect(business.documents.single.ownerId, 'op-1');
      expect(business.settings.titheRules.last.basisPoints, 0);

      final personal = ReferenceDataService.adaptContext(
        business,
        const OrganizationModel(kind: ProfileKind.personal, name: 'Moi'),
      );
      expect(personal.settings.organization.kind, ProfileKind.personal);
      expect(
        personal.categories
            .where((c) => !c.archived)
            .any((c) => c.name.contains('Salaire')),
        isTrue,
      );
      expect(personal.transactions.single.id, 'op-1');
    },
  );
}
