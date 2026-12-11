import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prinvesta/controllers/finance_controller.dart';
import 'package:prinvesta/controllers/import_export_controller.dart';
import 'package:prinvesta/controllers/session_controller.dart';
import 'package:prinvesta/core/database/app_database.dart';
import 'package:prinvesta/models/finance_data.dart';
import 'package:prinvesta/models/profile_model.dart';
import 'package:prinvesta/repositories/finance_repository.dart';
import 'package:prinvesta/services/backup_service.dart';
import 'package:prinvesta/services/encryption_service.dart';
import 'package:prinvesta/services/finance_service.dart';
import 'package:prinvesta/services/profile_reset_service.dart';
import 'package:prinvesta/services/profile_service.dart';

import '../helpers/fixtures.dart';

class _Session extends SessionController {
  _Session(this.initial);
  final SessionState initial;
  @override
  Future<SessionState> build() async => initial;
}

void main() {
  test('remise à zéro : suivi vide, comptes à zéro et automatismes coupés', () {
    final previous = fixture();
    final clean = const ProfileResetService().cleanData(
      previous,
      DateTime(2026, 12, 11),
    );
    expect(clean.transactions, isEmpty);
    expect(clean.budgets, isEmpty);
    expect(clean.commitments, isEmpty);
    expect(clean.plannedOperations, isEmpty);
    expect(clean.reviews, isEmpty);
    expect(clean.accounts.length, 3);
    expect(
      clean.accounts.every((account) => account.openingBalance == 0),
      isTrue,
    );
    expect(clean.settings.defaultCurrency, previous.settings.defaultCurrency);
    expect(clean.settings.notificationsEnabled, isFalse);
    expect(clean.settings.backgroundSyncEnabled, isFalse);
    expect(previous.accounts.first.openingBalance, 500000);
    const FinanceService().validate(clean);
  });

  for (final failBackup in [false, true]) {
    test(
      'sauvegarde avant reset : ${failBackup ? 'échec sans effacement' : 'restauration possible'}',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'prinvesta-reset-test-',
        );
        addTearDown(() => directory.delete(recursive: true));
        final salt = EncryptionService().randomSalt();
        const password = 'a-test-password';
        final key = await EncryptionService().deriveKey(
          password,
          salt,
          rounds: 10000,
        );
        final profile = ProfileModel(
          id: 'reset-test',
          name: 'Test',
          salt: salt,
          iterations: 10000,
        );
        final repo = FinanceRepository(
          AppDatabase(NativeDatabase.memory()),
          key,
          profile.id,
        );
        addTearDown(repo.close);
        var original = fixture();
        original = original.copyWith(
          transactions: [
            operation(original, 'income', OperationType.income, 10000),
          ],
        );
        await repo.save(original);
        var root = directory;
        if (failBackup) {
          final file = File('${directory.path}/not-a-directory');
          await file.writeAsString('occupied');
          root = Directory(file.path);
        }
        final container = ProviderContainer.test(
          overrides: [
            sessionControllerProvider.overrideWith(
              () => _Session(
                SessionState(
                  profiles: [profile],
                  activeProfile: profile,
                  repository: repo,
                ),
              ),
            ),
            profileServiceProvider.overrideWithValue(
              ProfileService(storageDirectory: root),
            ),
          ],
        );
        await container.read(sessionControllerProvider.future);
        await container.read(financeControllerProvider.future);
        final clean = const ProfileResetService().cleanData(
          original,
          DateTime(2026, 12, 11),
        );
        final operationFuture = container
            .read(importExportControllerProvider)
            .replaceWithSnapshot(clean, expectedProfileId: profile.id);
        if (failBackup) {
          await expectLater(
            operationFuture,
            throwsA(isA<FileSystemException>()),
          );
          expect((await repo.load()).toJson(), original.toJson());
        } else {
          final path = await operationFuture;
          final restored = await BackupService().decode(
            await File(path).readAsBytes(),
            password,
          );
          expect(restored.toJson(), original.toJson());
          expect((await repo.load()).toJson(), clean.toJson());
          await expectLater(
            container
                .read(importExportControllerProvider)
                .replaceWithSnapshot(
                  original,
                  expectedProfileId: 'a-different-profile',
                ),
            throwsFormatException,
          );
          expect((await repo.load()).toJson(), clean.toJson());
        }
      },
    );
  }
}
