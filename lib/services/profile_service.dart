import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/database/app_database.dart';
import '../models/finance_data.dart';
import '../models/profile_model.dart';
import '../repositories/finance_repository.dart';
import 'encryption_service.dart';

class ProfileService {
  ProfileService({this.storageDirectory, EncryptionService? encryption})
    : encryption = encryption ?? EncryptionService();
  final Directory? storageDirectory;
  Directory? _directory;
  final EncryptionService encryption;
  Future<Directory> get directory async {
    final root =
        _directory ??
        storageDirectory ??
        Directory(
          p.join((await getApplicationSupportDirectory()).path, 'Prinvesta'),
        );
    await root.create(recursive: true);
    _directory = root;
    return root;
  }

  Future<List<ProfileModel>> list() async {
    final root = await directory;
    final file = File(p.join(root.path, 'profiles.json'));
    final backup = File(p.join(root.path, 'profiles.json.bak'));
    if (!await file.exists()) {
      if (!await backup.exists()) return [];
      await backup.copy(file.path);
    }
    try {
      return _decodeProfiles(await file.readAsString());
    } catch (_) {
      if (!await backup.exists()) rethrow;
      final profiles = _decodeProfiles(await backup.readAsString());
      await backup.copy(file.path);
      return profiles;
    }
  }

  List<ProfileModel> _decodeProfiles(String raw) => (jsonDecode(raw) as List)
      .map((e) => ProfileModel.fromJson(Map<String, dynamic>.from(e)))
      .toList();

  Future<FinanceRepository> open(ProfileModel profile, String password) async {
    final key = await encryption.deriveKey(
      password,
      profile.salt,
      rounds: profile.iterations,
    );
    return openWithKey(profile, key);
  }

  Future<FinanceRepository> openWithKey(
    ProfileModel profile,
    SecretKey key,
  ) async {
    if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(profile.id)) {
      throw const FormatException('Profil invalide.');
    }
    final file = File(p.join((await directory).path, '${profile.id}.sqlite'));
    if (!await file.exists()) {
      throw const FormatException('Base du profil introuvable.');
    }
    final repo = FinanceRepository(
      AppDatabase(NativeDatabase.createInBackground(file)),
      key,
      profile.id,
      encryption: encryption,
    );
    try {
      await repo.verify();
      return repo;
    } catch (_) {
      await repo.close();
      rethrow;
    }
  }

  Future<(ProfileModel, FinanceRepository)> create(
    String name,
    String password,
    FinanceData data,
  ) async {
    if (name.trim().isEmpty || password.length < 10) {
      throw const FormatException(
        'Indiquez un nom et un mot de passe de 10 caractères minimum.',
      );
    }
    final profile = ProfileModel(
      id: const Uuid().v4(),
      name: name.trim(),
      salt: encryption.randomSalt(),
    );
    final key = await encryption.deriveKey(password, profile.salt);
    final repo = FinanceRepository(
      AppDatabase(
        NativeDatabase.createInBackground(
          File(p.join((await directory).path, '${profile.id}.sqlite')),
        ),
      ),
      key,
      profile.id,
      encryption: encryption,
    );
    try {
      await repo.save(data);
      final profiles = [...await list(), profile];
      final manifest = File(p.join((await directory).path, 'profiles.json'));
      final backup = File('${manifest.path}.bak');
      if (await manifest.exists()) await manifest.copy(backup.path);
      final temporary = File('${manifest.path}.tmp');
      await temporary.writeAsString(
        jsonEncode(profiles.map((e) => e.toJson()).toList()),
        flush: true,
      );
      await temporary.rename(manifest.path);
      await manifest.copy(backup.path);
      return (profile, repo);
    } catch (_) {
      await repo.close();
      rethrow;
    }
  }
}
