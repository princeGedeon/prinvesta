import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart';

import '../core/database/app_database.dart';
import '../models/finance_data.dart';
import '../services/encryption_service.dart';
import '../services/finance_service.dart';

class FinanceRepository {
  FinanceRepository(
    this.database,
    this.key,
    this.profileId, {
    EncryptionService? encryption,
  }) : encryption = encryption ?? EncryptionService();
  final AppDatabase database;
  final SecretKey key;
  final String profileId;
  final EncryptionService encryption;
  bool _closed = false;
  Future<void> _pending = Future.value();
  String _context(String collection, String id) =>
      'Prinvesta/1/$profileId/$collection/$id';

  Future<void> verify() async {
    final row =
        await (database.select(database.vaultRecords)..where(
              (t) => t.collection.equals('meta') & t.recordId.equals('check'),
            ))
            .getSingle();
    final clear = await encryption.decrypt(
      row.sealedPayload,
      key,
      context: _context('meta', 'check'),
    );
    if (clear != 'Prinvesta vault 1') {
      throw const FormatException('Profil endommagé.');
    }
  }

  Future<FinanceData> load() async {
    final rows = await database.select(database.vaultRecords).get();
    final manifest = rows
        .where((r) => r.collection == 'meta' && r.recordId == 'manifest')
        .firstOrNull;
    if (manifest == null) {
      throw const FormatException(
        'Le manifeste de sécurité du profil est absent.',
      );
    }
    final actual = await _digest(
      rows
          .where((r) => r.recordId != 'manifest' || r.collection != 'meta')
          .map((r) => '${r.collection}/${r.recordId}:${r.sealedPayload}')
          .toList(),
    );
    final expected = await encryption.decrypt(
      manifest.sealedPayload,
      key,
      context: _context('meta', 'manifest'),
    );
    if (actual != expected) {
      throw const FormatException(
        'Le profil est incomplet ou a été altéré. Restaurez une sauvegarde.',
      );
    }
    final json = <String, dynamic>{
      'schemaVersion': 1,
      'accounts': <dynamic>[],
      'categories': <dynamic>[],
      'transactions': <dynamic>[],
      'budgets': <dynamic>[],
      'commitments': <dynamic>[],
      'plannedOperations': <dynamic>[],
      'reviews': <dynamic>[],
      'documents': <dynamic>[],
    };
    for (final row in rows) {
      if (row.collection == 'meta') continue;
      final clear = jsonDecode(
        await encryption.decrypt(
          row.sealedPayload,
          key,
          context: _context(row.collection, row.recordId),
        ),
      );
      if (row.collection == 'settings') {
        json['settings'] = clear;
      } else if (json[row.collection] is List) {
        (json[row.collection] as List).add(clear);
      } else {
        throw const FormatException('Collection de données inconnue.');
      }
    }
    final data = FinanceData.fromJson(json);
    const FinanceService().validate(data);
    return data;
  }

  Future<void> save(FinanceData data) {
    final operation = _pending.then((_) async {
      if (_closed) throw StateError('Le profil est verrouillé.');
      const FinanceService().validate(data);
      final records = <VaultRecordsCompanion>[];
      Future<void> add(
        String collection,
        String id,
        Object value, {
        bool raw = false,
      }) async {
        records.add(
          VaultRecordsCompanion.insert(
            collection: collection,
            recordId: id,
            sealedPayload: await encryption.encrypt(
              raw ? value as String : jsonEncode(value),
              key,
              context: _context(collection, id),
            ),
          ),
        );
      }

      await add('meta', 'check', 'Prinvesta vault 1', raw: true);
      await add('settings', 'settings', data.settings.toJson());
      final j = data.toJson();
      for (final collection in [
        'accounts',
        'categories',
        'transactions',
        'budgets',
        'commitments',
        'plannedOperations',
        'reviews',
        'documents',
      ]) {
        for (final item in j[collection] as List) {
          final id = switch (collection) {
            'budgets' => BudgetModel.fromJson(item).id,
            'reviews' => ReviewModel.fromJson(item).id,
            _ => item['id'] as String,
          };
          await add(collection, id, item);
        }
      }
      final digest = await _digest(
        records
            .map(
              (r) =>
                  '${r.collection.value}/${r.recordId.value}:${r.sealedPayload.value}',
            )
            .toList(),
      );
      await add('meta', 'manifest', digest, raw: true);
      await database.transaction(() async {
        await database.delete(database.vaultRecords).go();
        await database.batch(
          (b) => b.insertAll(database.vaultRecords, records),
        );
      });
    });
    _pending = operation.catchError((Object _) {});
    return operation;
  }

  Future<String> _digest(List<String> rows) async {
    rows.sort();
    final hash = await Sha256().hash(utf8.encode(jsonEncode(rows)));
    return base64Encode(hash.bytes);
  }

  Future<void> close() async {
    await _pending;
    _closed = true;
    await database.close();
  }
}
