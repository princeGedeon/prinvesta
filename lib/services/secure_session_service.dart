import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/profile_model.dart';

class StoredSession {
  const StoredSession({required this.profileId, required this.key});
  final String profileId;
  final SecretKey key;
}

/// Conserve la clé dérivée du profil dans le coffre sécurisé du système.
///
/// La clé n'est écrite que si l'utilisateur choisit « rester connecté » ou
/// active le déverrouillage biométrique. Un verrouillage simple ne l'efface
/// pas ; une déconnexion explicite l'efface.
class SecureSessionService {
  SecureSessionService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _profileKey = 'prinvesta.session.profile';
  static const _keyKey = 'prinvesta.session.key';
  static const _lastProfileKey = 'prinvesta.session.lastProfile';
  static const _biometricKey = 'prinvesta.session.biometric';
  static const _stayKey = 'prinvesta.session.stay';

  Future<StoredSession?> read() async {
    try {
      final profileId = await _storage.read(key: _profileKey);
      final raw = await _storage.read(key: _keyKey);
      if (profileId == null || raw == null) return null;
      final bytes = base64Decode(raw);
      if (bytes.length != 32) return null;
      return StoredSession(profileId: profileId, key: SecretKey(bytes));
    } catch (_) {
      return null;
    }
  }

  Future<void> save(ProfileModel profile, SecretKey key) async {
    try {
      final bytes = await key.extractBytes();
      await _storage.write(key: _profileKey, value: profile.id);
      await _storage.write(key: _keyKey, value: base64Encode(bytes));
      await _storage.write(key: _lastProfileKey, value: profile.id);
    } catch (_) {
      // Le déverrouillage par mot de passe reste disponible.
    }
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: _profileKey);
      await _storage.delete(key: _keyKey);
    } catch (_) {}
  }

  Future<String?> lastProfileId() async {
    try {
      return await _storage.read(key: _lastProfileKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> rememberProfile(String profileId) async {
    try {
      await _storage.write(key: _lastProfileKey, value: profileId);
    } catch (_) {}
  }

  Future<bool> biometricEnabled() async {
    try {
      return await _storage.read(key: _biometricKey) == 'true';
    } catch (_) {
      return false;
    }
  }

  Future<void> setBiometricEnabled(bool value) async {
    try {
      await _storage.write(key: _biometricKey, value: value.toString());
    } catch (_) {}
  }

  Future<bool> staySignedIn() async {
    try {
      final value = await _storage.read(key: _stayKey);
      return value == null || value == 'true';
    } catch (_) {
      return true;
    }
  }

  Future<void> setStaySignedIn(bool value) async {
    try {
      await _storage.write(key: _stayKey, value: value.toString());
    } catch (_) {}
  }
}
