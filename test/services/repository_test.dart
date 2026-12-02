import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prinvesta/core/database/app_database.dart';
import 'package:prinvesta/repositories/finance_repository.dart';
import 'package:prinvesta/services/encryption_service.dart';

import '../helpers/fixtures.dart';

void main() {
  test(
    'SQLite ne reçoit que des charges chiffrées, puis recharge le profil',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      final repo = FinanceRepository(
        database,
        SecretKey(List.filled(32, 7)),
        'test-profile',
      );
      addTearDown(repo.close);
      final data = fixture();
      await repo.save(data);
      await repo.verify();
      final rows = await database.select(database.vaultRecords).get();
      final stored = rows.map((r) => r.sealedPayload).join();
      expect(stored, isNot(contains('Salaire')));
      expect(stored, isNot(contains('openingBalance')));
      final restored = await repo.load();
      expect(restored.toJson(), data.toJson());
    },
  );
  test(
    'une transaction invalide ne modifie pas les données sauvegardées',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      final repo = FinanceRepository(
        database,
        SecretKey(List.filled(32, 4)),
        'test-profile',
      );
      addTearDown(repo.close);
      final data = fixture();
      await repo.save(data);
      await expectLater(
        repo.save(
          data.copyWith(accounts: [data.accounts.first, data.accounts.first]),
        ),
        throwsFormatException,
      );
      expect((await repo.load()).toJson(), data.toJson());
    },
  );
  test(
    'AES-GCM refuse une autre clé, un autre contexte ou une altération',
    () async {
      final service = EncryptionService(), key = SecretKey(List.filled(32, 1));
      final sealed = await service.encrypt(
        'confidentiel',
        key,
        context: 'profile/one',
      );
      expect(
        await service.decrypt(sealed, key, context: 'profile/one'),
        'confidentiel',
      );
      await expectLater(
        service.decrypt(
          sealed,
          SecretKey(List.filled(32, 2)),
          context: 'profile/one',
        ),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
      await expectLater(
        service.decrypt(sealed, key, context: 'profile/two'),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
      final box = jsonDecode(sealed) as Map<String, dynamic>;
      final cipher = base64Decode(box['cipher']);
      cipher[0] ^= 1;
      box['cipher'] = base64Encode(cipher);
      await expectLater(
        service.decrypt(jsonEncode(box), key, context: 'profile/one'),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
    },
  );
  test('chaque chiffrement utilise un nonce différent', () async {
    final service = EncryptionService(), key = SecretKey(List.filled(32, 1));
    expect(
      await service.encrypt('same', key, context: 'same'),
      isNot(await service.encrypt('same', key, context: 'same')),
    );
  });
}
