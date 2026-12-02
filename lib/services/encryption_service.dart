import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Chiffrement applicatif des enregistrements (pas un chiffrement du fichier SQLite).
class EncryptionService {
  static const iterations = 600000;
  final _cipher = AesGcm.with256bits();
  String randomSalt() =>
      base64Encode(List<int>.generate(32, (_) => Random.secure().nextInt(256)));

  Future<SecretKey> deriveKey(
    String password,
    String salt, {
    int rounds = iterations,
  }) async {
    final bytes = await Isolate.run(() async {
      final key =
          await Pbkdf2(
            macAlgorithm: Hmac.sha256(),
            iterations: rounds,
            bits: 256,
          ).deriveKey(
            secretKey: SecretKey(utf8.encode(password)),
            nonce: base64Decode(salt),
          );
      return key.extractBytes();
    });
    return SecretKey(bytes);
  }

  Future<String> encrypt(
    String clear,
    SecretKey key, {
    required String context,
  }) async {
    final box = await _cipher.encrypt(
      utf8.encode(clear),
      secretKey: key,
      aad: utf8.encode(context),
    );
    return jsonEncode({
      'nonce': base64Encode(box.nonce),
      'cipher': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    });
  }

  Future<String> decrypt(
    String sealed,
    SecretKey key, {
    required String context,
  }) async {
    final j = jsonDecode(sealed) as Map<String, dynamic>;
    final bytes = await _cipher.decrypt(
      SecretBox(
        base64Decode(j['cipher']),
        nonce: base64Decode(j['nonce']),
        mac: Mac(base64Decode(j['mac'])),
      ),
      secretKey: key,
      aad: utf8.encode(context),
    );
    return utf8.decode(bytes);
  }
}
