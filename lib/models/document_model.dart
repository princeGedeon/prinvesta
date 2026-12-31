import 'dart:convert';
import 'dart:typed_data';

enum DocumentKind {
  invoice('Facture'),
  receipt('Reçu'),
  payroll('Personnel / paie'),
  contract('Contrat'),
  other('Autre');

  const DocumentKind(this.label);
  final String label;
}

enum DocumentOwner { transaction, commitment, plan }

class DocumentModel {
  const DocumentModel({
    required this.id,
    required this.fileName,
    required this.contentBase64,
    required this.date,
    this.title = '',
    this.reference = '',
    this.kind = DocumentKind.other,
    this.owner,
    this.ownerId,
  });

  final String id, fileName, contentBase64, title, reference;
  final DateTime date;
  final DocumentKind kind;
  final DocumentOwner? owner;
  final String? ownerId;
  Uint8List get bytes => base64Decode(contentBase64);
  int get estimatedSize => (contentBase64.length * 3) ~/ 4;

  DocumentModel link(DocumentOwner? type, String? id) => DocumentModel(
    id: this.id,
    fileName: fileName,
    contentBase64: contentBase64,
    date: date,
    title: title,
    reference: reference,
    kind: kind,
    owner: type,
    ownerId: id,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'fileName': fileName,
    'contentBase64': contentBase64,
    'date': date.toIso8601String(),
    'title': title,
    'reference': reference,
    'kind': kind.name,
    'owner': owner?.name,
    'ownerId': ownerId,
  };

  factory DocumentModel.fromJson(Map<String, dynamic> json) => DocumentModel(
    id: json['id'] as String,
    fileName: json['fileName'] as String,
    contentBase64: json['contentBase64'] as String,
    date: DateTime.parse(json['date'] as String),
    title: json['title'] as String? ?? '',
    reference: json['reference'] as String? ?? '',
    kind: DocumentKind.values.byName(json['kind'] as String? ?? 'other'),
    owner: json['owner'] == null
        ? null
        : DocumentOwner.values.byName(json['owner']),
    ownerId: json['ownerId'] as String?,
  );
}
