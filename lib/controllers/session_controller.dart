import 'package:cryptography/cryptography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/finance_data.dart';
import '../models/profile_model.dart';
import '../repositories/finance_repository.dart';
import '../services/biometric_service.dart';
import '../services/profile_service.dart';
import '../services/secure_session_service.dart';

final profileServiceProvider = Provider((ref) => ProfileService());
final secureSessionServiceProvider = Provider((ref) => SecureSessionService());
final biometricServiceProvider = Provider((ref) => BiometricService());

final sessionControllerProvider =
    AsyncNotifierProvider<SessionController, SessionState>(
      SessionController.new,
    );

class SessionState {
  const SessionState({
    required this.profiles,
    this.activeProfile,
    this.repository,
    this.lastProfileId,
    this.hasStoredSession = false,
    this.biometricEnabled = false,
    this.staySignedIn = true,
    this.pendingBiometric = false,
  });

  final List<ProfileModel> profiles;
  final ProfileModel? activeProfile;
  final FinanceRepository? repository;
  final String? lastProfileId;
  final bool hasStoredSession;
  final bool biometricEnabled;
  final bool staySignedIn;
  final bool pendingBiometric;

  bool get unlocked => repository != null;

  SessionState copyWith({
    List<ProfileModel>? profiles,
    ProfileModel? activeProfile,
    FinanceRepository? repository,
    String? lastProfileId,
    bool? hasStoredSession,
    bool? biometricEnabled,
    bool? staySignedIn,
    bool? pendingBiometric,
    bool clearActiveProfile = false,
    bool clearRepository = false,
  }) => SessionState(
    profiles: profiles ?? this.profiles,
    activeProfile: clearActiveProfile
        ? null
        : activeProfile ?? this.activeProfile,
    repository: clearRepository ? null : repository ?? this.repository,
    lastProfileId: lastProfileId ?? this.lastProfileId,
    hasStoredSession: hasStoredSession ?? this.hasStoredSession,
    biometricEnabled: biometricEnabled ?? this.biometricEnabled,
    staySignedIn: staySignedIn ?? this.staySignedIn,
    pendingBiometric: pendingBiometric ?? this.pendingBiometric,
  );
}

class SessionController extends AsyncNotifier<SessionState> {
  @override
  Future<SessionState> build() async {
    final profiles = await ref.read(profileServiceProvider).list();
    final secure = ref.read(secureSessionServiceProvider);
    final stored = await secure.read();
    final lastProfileId = await secure.lastProfileId();
    final biometricEnabled = await secure.biometricEnabled();
    final staySignedIn = await secure.staySignedIn();

    ProfileModel? active;
    FinanceRepository? repository;
    var hasStoredSession = stored != null;

    if (stored != null) {
      final profile = profiles
          .where((p) => p.id == stored.profileId)
          .firstOrNull;
      if (profile == null) {
        await secure.clear();
        hasStoredSession = false;
      } else if (biometricEnabled) {
        // La clé reste disponible, mais l'ouverture attend l'empreinte.
      } else if (staySignedIn) {
        try {
          repository = await ref
              .read(profileServiceProvider)
              .openWithKey(profile, stored.key);
          active = profile;
        } catch (_) {
          await secure.clear();
          hasStoredSession = false;
        }
      } else {
        await secure.clear();
        hasStoredSession = false;
      }
    }

    return SessionState(
      profiles: profiles,
      activeProfile: active,
      repository: repository,
      lastProfileId: lastProfileId,
      hasStoredSession: hasStoredSession,
      biometricEnabled: biometricEnabled,
      staySignedIn: staySignedIn,
      pendingBiometric:
          hasStoredSession && biometricEnabled && repository == null,
    );
  }

  Future<void> unlock(
    ProfileModel profile,
    String password, {
    bool remember = true,
  }) async {
    try {
      final repository = await ref
          .read(profileServiceProvider)
          .open(profile, password);
      await _activate(profile, repository, remember: remember);
    } on SecretBoxAuthenticationError {
      throw const FormatException(
        'Mot de passe incorrect ou données endommagées.',
      );
    }
  }

  Future<bool> unlockWithBiometrics() async {
    final current = state.value;
    if (current == null ||
        !current.biometricEnabled ||
        !current.hasStoredSession ||
        current.unlocked) {
      return false;
    }
    final ok = await ref.read(biometricServiceProvider).authenticate();
    if (!ok) {
      if (state.value != null) {
        state = AsyncData(state.value!.copyWith(pendingBiometric: false));
      }
      return false;
    }
    await _openStoredSession();
    return true;
  }

  Future<void> _openStoredSession() async {
    final secure = ref.read(secureSessionServiceProvider);
    final stored = await secure.read();
    if (stored == null) {
      throw const FormatException(
        'Aucune session enregistrée. Utilisez votre mot de passe.',
      );
    }
    final current = state.requireValue;
    final profile = current.profiles
        .where((p) => p.id == stored.profileId)
        .firstOrNull;
    if (profile == null) {
      await secure.clear();
      throw const FormatException(
        'Le profil associé à cette session est introuvable.',
      );
    }
    final repository = await ref
        .read(profileServiceProvider)
        .openWithKey(profile, stored.key);
    await _activate(profile, repository, remember: true, saveSession: false);
  }

  Future<void> create(String name, String password, FinanceData data) async {
    final service = ref.read(profileServiceProvider);
    final secure = ref.read(secureSessionServiceProvider);
    final (profile, repository) = await service.create(name, password, data);
    await secure.save(profile, repository.key);
    await secure.rememberProfile(profile.id);
    final biometricEnabled = await secure.biometricEnabled();
    final staySignedIn = await secure.staySignedIn();
    state = AsyncData(
      SessionState(
        profiles: await service.list(),
        activeProfile: profile,
        repository: repository,
        lastProfileId: profile.id,
        hasStoredSession: true,
        biometricEnabled: biometricEnabled,
        staySignedIn: staySignedIn,
        pendingBiometric: false,
      ),
    );
  }

  Future<void> _activate(
    ProfileModel profile,
    FinanceRepository repository, {
    required bool remember,
    bool saveSession = true,
  }) async {
    final secure = ref.read(secureSessionServiceProvider);
    final biometricEnabled = await secure.biometricEnabled();
    final staySignedIn = await secure.staySignedIn();
    final shouldSave = saveSession && (remember || biometricEnabled);
    if (shouldSave) {
      await secure.save(profile, repository.key);
    } else if (!biometricEnabled) {
      await secure.clear();
    }
    await secure.rememberProfile(profile.id);
    final stored = await secure.read();
    final previous = state.value?.repository;
    state = AsyncData(
      SessionState(
        profiles: state.requireValue.profiles,
        activeProfile: profile,
        repository: repository,
        lastProfileId: profile.id,
        hasStoredSession: stored != null,
        biometricEnabled: biometricEnabled,
        staySignedIn: staySignedIn,
        pendingBiometric: false,
      ),
    );
    await previous?.close();
  }

  Future<void> lock() async {
    final current = state.value;
    if (current == null || !current.unlocked) return;
    final secure = ref.read(secureSessionServiceProvider);
    final stored = await secure.read();
    state = AsyncData(
      current.copyWith(
        clearActiveProfile: true,
        clearRepository: true,
        hasStoredSession: stored != null,
        pendingBiometric: stored != null && current.biometricEnabled,
      ),
    );
    await current.repository?.close();
  }

  Future<void> logout() async {
    final current = state.value;
    final secure = ref.read(secureSessionServiceProvider);
    await secure.clear();
    state = AsyncData(
      (current ?? const SessionState(profiles: [])).copyWith(
        clearActiveProfile: true,
        clearRepository: true,
        hasStoredSession: false,
        pendingBiometric: false,
      ),
    );
    await current?.repository?.close();
  }

  Future<void> setBiometricEnabled(bool value) async {
    final secure = ref.read(secureSessionServiceProvider);
    await secure.setBiometricEnabled(value);
    final current = state.value;
    if (current == null) return;
    if (value && current.repository != null && current.activeProfile != null) {
      await secure.save(current.activeProfile!, current.repository!.key);
    }
    if (!value && !current.staySignedIn) {
      await secure.clear();
    }
    final stored = await secure.read();
    state = AsyncData(
      current.copyWith(
        biometricEnabled: value,
        hasStoredSession: stored != null,
        pendingBiometric: false,
      ),
    );
  }

  Future<void> setStaySignedIn(bool value) async {
    final secure = ref.read(secureSessionServiceProvider);
    await secure.setStaySignedIn(value);
    final current = state.value;
    if (current == null) return;
    if (value && current.repository != null && current.activeProfile != null) {
      await secure.save(current.activeProfile!, current.repository!.key);
    }
    if (!value && !current.biometricEnabled) {
      await secure.clear();
    }
    final stored = await secure.read();
    state = AsyncData(
      current.copyWith(staySignedIn: value, hasStoredSession: stored != null),
    );
  }
}
