import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../models/finance_data.dart';

class DocumentService {
  static const maxFileBytes = 5 * 1024 * 1024;
  static const maxProfileBytes = 20 * 1024 * 1024;

  Future<DocumentModel?> pick() async {
    final file = await FilePicker.pickFile(type: FileType.any);
    if (file == null) return null;
    final length = await file.length();
    if (length == null || length <= 0 || length > maxFileBytes) {
      throw const FormatException(
        'Choisissez un fichier non vide de 5 Mo maximum.',
      );
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > maxFileBytes) {
      throw const FormatException('Fichier trop volumineux.');
    }
    return DocumentModel(
      id: const Uuid().v4(),
      fileName: safeName(file.name),
      contentBase64: base64Encode(bytes),
      date: DateTime.now(),
    );
  }

  static String safeName(String name) {
    final result = p.posix
        .basename(name.replaceAll('\\', '/'))
        .replaceAll(RegExp(r'[\x00-\x1f<>:"/\\|?*]'), '_');
    return result.isEmpty || result == '.' || result == '..'
        ? 'document.bin'
        : result;
  }

  Future<void> saveCopy(DocumentModel document) => FilePicker.saveFile(
    fileName: safeName(document.fileName),
    bytes: document.bytes,
    dialogTitle: 'Exporter une copie non chiffrée du justificatif',
  ).then((_) {});

  static void validate(FinanceData data) {
    var total = 0;
    final ids = <String>{};
    for (final document in data.documents) {
      if (!ids.add(document.id) ||
          document.id.isEmpty ||
          document.fileName != safeName(document.fileName) ||
          document.estimatedSize > maxFileBytes + 2) {
        throw const FormatException(
          'Justificatif invalide ou trop volumineux.',
        );
      }
      Uint8List bytes;
      try {
        bytes = document.bytes;
      } catch (_) {
        throw const FormatException('Contenu du justificatif invalide.');
      }
      total += bytes.length;
      if (bytes.isEmpty ||
          bytes.length > maxFileBytes ||
          total > maxProfileBytes) {
        throw const FormatException(
          'Limite : 5 Mo par fichier, 20 Mo de justificatifs par profil.',
        );
      }
      final exists = switch (document.owner) {
        null => document.ownerId == null,
        DocumentOwner.transaction => data.transactions.any(
          (t) => t.id == document.ownerId,
        ),
        DocumentOwner.commitment => data.commitments.any(
          (t) => t.id == document.ownerId,
        ),
        DocumentOwner.plan => data.plannedOperations.any(
          (t) => t.id == document.ownerId,
        ),
      };
      if (!exists) {
        throw const FormatException(
          'La pièce pointe vers un élément introuvable.',
        );
      }
    }
  }
}
