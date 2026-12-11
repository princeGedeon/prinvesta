import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../models/finance_data.dart';
import '../models/profile_model.dart';
import 'encryption_service.dart';
import 'finance_service.dart';

class BackupService {
  BackupService({EncryptionService? encryption})
    : encryption = encryption ?? EncryptionService();
  final EncryptionService encryption;
  Future<Uint8List> encode(
    FinanceData data,
    SecretKey key,
    ProfileModel profile,
  ) async => Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'format': 'prinvesta-backup',
        'version': 1,
        'salt': profile.salt,
        'iterations': profile.iterations,
        'payload': await encryption.encrypt(
          jsonEncode(data.toJson()),
          key,
          context: 'Prinvesta backup/1',
        ),
      }),
    ),
  );
  Future<FinanceData> decode(Uint8List bytes, String password) async {
    if (bytes.length > 100 * 1024 * 1024) {
      throw const FormatException('Sauvegarde trop volumineuse.');
    }
    final j = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    if (j['format'] != 'prinvesta-backup' || j['version'] != 1) {
      throw const FormatException('Sauvegarde Prinvesta non reconnue.');
    }
    final iterations = j['iterations'] as int;
    if (iterations < 10000 || iterations > 2000000) {
      throw const FormatException('Paramètres de chiffrement invalides.');
    }
    final key = await encryption.deriveKey(
      password,
      j['salt'],
      rounds: iterations,
    );
    try {
      final clear = await encryption.decrypt(
        j['payload'],
        key,
        context: 'Prinvesta backup/1',
      );
      final data = FinanceData.fromJson(
        jsonDecode(clear) as Map<String, dynamic>,
      );
      const FinanceService().validate(data);
      return data;
    } on SecretBoxAuthenticationError {
      throw const FormatException(
        'Mot de passe incorrect ou sauvegarde endommagée.',
      );
    }
  }
}
