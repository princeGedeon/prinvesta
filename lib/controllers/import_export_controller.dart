import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../models/finance_data.dart';
import '../models/export_options.dart';
import '../services/backup_service.dart';
import '../services/excel_import_service.dart';
import '../services/export_service.dart';
import 'finance_controller.dart';
import 'session_controller.dart';

final importExportControllerProvider = Provider(
  (ref) => ImportExportController(ref),
);

class ImportExportController {
  ImportExportController(this.ref);
  final Ref ref;
  Future<Uint8List?> pick(List<String> extensions) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: extensions,
    );
    if (file == null) return null;
    if ((await file.length() ?? 21 * 1024 * 1024) > 20 * 1024 * 1024) {
      throw const FormatException('Fichier trop volumineux (20 Mo maximum).');
    }
    return file.readAsBytes();
  }

  Future<ImportPreview?> previewExcel() async {
    final bytes = await pick(['xlsx', 'xlsm']);
    return bytes == null ? null : ExcelImportService().preview(bytes);
  }

  Future<Uri?> export(String format, {ExportOptions? options}) async {
    final data = ref.read(financeControllerProvider).requireValue!;
    final month = ref.read(selectedMonthProvider);
    final service = ExportService();
    final bytes = switch (format) {
      'xlsx' => service.excel(
        data,
        month,
        options:
            options ?? ExportOptions(currency: data.settings.defaultCurrency),
      ),
      'csv' => service.csv(data, options: options),
      'pdf' => await service.pdf(data, month, options: options),
      'prinvesta' => await backupBytes(data),
      _ => throw ArgumentError('Format inconnu.'),
    };
    return FilePicker.saveFile(
      fileName: format == 'prinvesta'
          ? 'Prinvesta_sauvegarde_${DateTime.now().millisecondsSinceEpoch}.prinvesta'
          : 'Prinvesta_${options?.from?.toIso8601String().substring(0, 10) ?? 'tout'}_${options?.to?.toIso8601String().substring(0, 10) ?? 'journal'}_${options?.currency.code ?? data.settings.defaultCurrency.code}.$format',
      bytes: bytes,
      dialogTitle:
          'Enregistrer ${format == 'prinvesta' ? 'la sauvegarde chiffrée' : 'l’export non chiffré'}',
    );
  }

  Future<Uint8List> backupBytes(FinanceData data) {
    final session = ref.read(sessionControllerProvider).requireValue;
    return BackupService().encode(
      data,
      session.repository!.key,
      session.activeProfile!,
    );
  }

  Future<String> replaceWithSnapshot(
    FinanceData data, {
    String? expectedProfileId,
  }) async {
    final session = ref.read(sessionControllerProvider).requireValue;
    final profileId = session.activeProfile?.id;
    if (profileId == null ||
        (expectedProfileId != null && profileId != expectedProfileId)) {
      throw const FormatException(
        'Le profil a changé. Recommencez la confirmation.',
      );
    }
    final previous = ref.read(financeControllerProvider).requireValue!;
    final bytes = await backupBytes(previous);
    final root = await ref.read(profileServiceProvider).directory;
    final snapshots = Directory(p.join(root.path, 'snapshots'));
    await snapshots.create(recursive: true);
    final snapshot = File(
      p.join(
        snapshots.path,
        '${session.activeProfile!.id}-${DateTime.now().microsecondsSinceEpoch}.prinvesta',
      ),
    );
    await snapshot.writeAsBytes(bytes, flush: true);
    await ref
        .read(financeControllerProvider.notifier)
        .replace(data, expectedProfileId: profileId);
    return snapshot.path;
  }
}
