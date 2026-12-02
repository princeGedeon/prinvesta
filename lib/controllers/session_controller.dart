import 'package:cryptography/cryptography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/finance_data.dart';
import '../models/profile_model.dart';
import '../repositories/finance_repository.dart';
import '../services/profile_service.dart';

final profileServiceProvider = Provider((ref) => ProfileService());
final sessionControllerProvider =
    AsyncNotifierProvider<SessionController, SessionState>(
      SessionController.new,
    );

class SessionState {
  const SessionState({
    required this.profiles,
    this.activeProfile,
    this.repository,
  });
  final List<ProfileModel> profiles;
  final ProfileModel? activeProfile;
  final FinanceRepository? repository;
  bool get unlocked => repository != null;
}

class SessionController extends AsyncNotifier<SessionState> {
  @override
  Future<SessionState> build() async =>
      SessionState(profiles: await ref.read(profileServiceProvider).list());

  Future<void> unlock(ProfileModel profile, String password) async {
    try {
      final repo = await ref
          .read(profileServiceProvider)
          .open(profile, password);
      final previous = state.value?.repository;
      state = AsyncData(
        SessionState(
          profiles: state.requireValue.profiles,
          activeProfile: profile,
          repository: repo,
        ),
      );
      await previous?.close();
    } on SecretBoxAuthenticationError {
      throw const FormatException(
        'Mot de passe incorrect ou données endommagées.',
      );
    }
  }

  Future<void> create(String name, String password, FinanceData data) async {
    final service = ref.read(profileServiceProvider);
    final (profile, repo) = await service.create(name, password, data);
    state = AsyncData(
      SessionState(
        profiles: await service.list(),
        activeProfile: profile,
        repository: repo,
      ),
    );
  }

  Future<void> lock() async {
    final current = state.value;
    if (current == null || !current.unlocked) return;
    state = AsyncData(SessionState(profiles: current.profiles));
    await current.repository?.close();
  }
}
