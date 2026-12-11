import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../controllers/import_export_controller.dart';
import '../../controllers/session_controller.dart';
import '../../models/finance_data.dart';
import '../../models/profile_model.dart';
import '../../services/backup_service.dart';
import '../widgets/page_widgets.dart';
import '../widgets/prinvesta_logo.dart';
import '../widgets/record_editor.dart';

class UnlockView extends ConsumerStatefulWidget {
  const UnlockView({super.key});
  @override
  ConsumerState<UnlockView> createState() => _UnlockViewState();
}

class _UnlockViewState extends ConsumerState<UnlockView> {
  final _password = TextEditingController();
  String? _profile, _error;
  bool _busy = false, _visible = false;
  bool? _rememberOverride;
  bool _biometricBusy = false, _biometricPrompted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _maybePromptBiometrics(),
    );
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  ProfileModel? _selected(SessionState session) {
    if (session.profiles.isEmpty) return null;
    final id = _profile ?? session.lastProfileId ?? session.profiles.first.id;
    return session.profiles.where((p) => p.id == id).firstOrNull ??
        session.profiles.first;
  }

  bool _remember(SessionState session) =>
      _rememberOverride ?? session.staySignedIn;

  void _maybePromptBiometrics() {
    if (!mounted || _biometricPrompted) return;
    final session = ref.read(sessionControllerProvider).value;
    if (session != null && session.pendingBiometric && !session.unlocked) {
      _biometricPrompted = true;
      _biometricUnlock();
    }
  }

  Future<void> _biometricUnlock() async {
    if (_biometricBusy) return;
    setState(() {
      _biometricBusy = true;
      _error = null;
    });
    try {
      await ref.read(sessionControllerProvider.notifier).unlockWithBiometrics();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e.toString().replaceFirst('FormatException: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _biometricBusy = false);
    }
  }

  Future<void> _unlock() async {
    final session = ref.read(sessionControllerProvider).value;
    final profile = session == null ? null : _selected(session);
    if (profile == null) return;
    final remember = _remember(session!);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(secureSessionServiceProvider).setStaySignedIn(remember);
      await ref
          .read(sessionControllerProvider.notifier)
          .unlock(profile, _password.text, remember: remember);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString().replaceFirst('FormatException: ', '');
        });
      }
    }
  }

  Future<void> _restore() async {
    final bytes = await ref.read(importExportControllerProvider).pick([
      'prinvesta',
    ]);
    if (bytes == null || !mounted) return;
    String? backupPassword;
    await showRecordEditor(
      context,
      title: 'Ouvrir la sauvegarde',
      description:
          'Utilisez le mot de passe du profil au moment de la sauvegarde.',
      fields: const [
        EditorField(
          'password',
          'Mot de passe de la sauvegarde',
          kind: FieldKind.password,
        ),
      ],
      onSave: (v) async {
        backupPassword = v['password'] as String;
      },
    );
    if (backupPassword == null || !mounted) return;
    FinanceData data;
    try {
      data = await BackupService().decode(bytes, backupPassword!);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('FormatException: ', '')),
            backgroundColor: AppColors.danger,
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    String? name, password;
    await showRecordEditor(
      context,
      title: 'Créer le profil restauré',
      description: 'Choisissez un nom et un nouveau mot de passe pour ce profil sur cet appareil.',
      fields: const [
        EditorField('name', 'Nom du profil'),
        EditorField(
          'password',
          'Nouveau mot de passe',
          kind: FieldKind.password,
          help: '10 caractères minimum.',
        ),
        EditorField(
          'confirm',
          'Confirmer le mot de passe',
          kind: FieldKind.password,
        ),
      ],
      onSave: (v) async {
        final value = v['password'] as String;
        if (value != v['confirm']) {
          throw const FormatException(
            'Les mots de passe ne correspondent pas.',
          );
        }
        if (value.length < 10) {
          throw const FormatException(
            'Le mot de passe doit contenir au moins 10 caractères.',
          );
        }
        name = v['name'] as String;
        password = value;
      },
    );
    if (name == null || password == null || !mounted) return;
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .create(name!, password!, data);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('FormatException: ', '')),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionControllerProvider, (_, _) => _maybePromptBiometrics());
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 470),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: PrinvestaLogo(markSize: 56, textSize: 34),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Vos finances. Votre espace privé.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 32),
                  ref
                      .watch(sessionControllerProvider)
                      .when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, _) => InfoBanner(
                          'Impossible de lire la liste des profils : $e',
                          warning: true,
                        ),
                        data: (session) => Surface(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 18,
                            children: [
                              Text(
                                session.profiles.isEmpty
                                    ? 'Bienvenue chez vous'
                                    : 'Déverrouiller mon espace',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              if (session.profiles.isEmpty) ...[
                                const Text(
                                  'Créez un profil et répondez à quelques questions. Vos données restent sur cet appareil.',
                                ),
                                FilledButton(
                                  onPressed: () => context.go('/setup'),
                                  child: const Text('Configurer Prinvesta'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _busy || _biometricBusy
                                      ? null
                                      : _restore,
                                  icon: const Icon(Icons.restore),
                                  label: const Text('Restaurer une sauvegarde'),
                                ),
                              ] else ...[
                                const Text(
                                  'Choisissez votre profil.',
                                  style: TextStyle(color: AppColors.muted),
                                ),
                                for (final profile in session.profiles)
                                  _ProfileTile(
                                    profile: profile,
                                    selected:
                                        profile.id == _selected(session)!.id,
                                    lastUsed:
                                        profile.id == session.lastProfileId,
                                    onTap: _busy || _biometricBusy
                                        ? null
                                        : () => setState(
                                            () => _profile = profile.id,
                                          ),
                                  ),
                                if (session.biometricEnabled &&
                                    session.hasStoredSession) ...[
                                  FilledButton.tonalIcon(
                                    onPressed: _busy || _biometricBusy
                                        ? null
                                        : _biometricUnlock,
                                    icon: _biometricBusy
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(Icons.fingerprint),
                                    label: Text(
                                      _biometricBusy
                                          ? 'Vérification…'
                                          : 'Déverrouiller avec l’empreinte',
                                    ),
                                  ),
                                  const Row(
                                    children: [
                                      Expanded(child: Divider()),
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        child: Text(
                                          'ou avec le mot de passe',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      ),
                                      Expanded(child: Divider()),
                                    ],
                                  ),
                                ],
                                TextField(
                                  controller: _password,
                                  obscureText: !_visible,
                                  enabled: !_busy && !_biometricBusy,
                                  onSubmitted: (_) => _busy || _biometricBusy
                                      ? null
                                      : _unlock(),
                                  decoration: InputDecoration(
                                    labelText: 'Mot de passe',
                                    suffixIcon: IconButton(
                                      onPressed: () =>
                                          setState(() => _visible = !_visible),
                                      icon: Icon(
                                        _visible
                                            ? Icons.visibility_off
                                            : Icons.visibility,
                                      ),
                                    ),
                                  ),
                                ),
                                CheckboxListTile(
                                  contentPadding: EdgeInsets.zero,
                                  value: _remember(session),
                                  onChanged: _busy || _biometricBusy
                                      ? null
                                      : (v) => setState(
                                          () => _rememberOverride = v ?? true,
                                        ),
                                  title: const Text(
                                    'Rester connecté sur cet appareil',
                                  ),
                                  subtitle: const Text(
                                    'Le profil reste disponible après une fermeture. Utilisez « Se déconnecter » pour effacer la session.',
                                  ),
                                ),
                                if (_error != null)
                                  InfoBanner(_error!, warning: true),
                                FilledButton(
                                  onPressed: _busy || _biometricBusy
                                      ? null
                                      : _unlock,
                                  child: Text(
                                    _busy ? 'Déchiffrement…' : 'Déverrouiller',
                                  ),
                                ),
                                TextButton(
                                  onPressed: _busy || _biometricBusy
                                      ? null
                                      : () => context.go('/setup'),
                                  child: const Text('Créer un autre profil'),
                                ),
                                TextButton.icon(
                                  onPressed: _busy || _biometricBusy
                                      ? null
                                      : _restore,
                                  icon: const Icon(Icons.restore, size: 18),
                                  label: const Text('Restaurer une sauvegarde'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                  const SizedBox(height: 22),
                  const Text(
                    'Aucun serveur ne reçoit vos opérations. Conservez votre mot de passe : il ne peut pas être récupéré.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.profile,
    required this.selected,
    required this.lastUsed,
    required this.onTap,
  });
  final ProfileModel profile;
  final bool selected, lastUsed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final trimmed = profile.name.trim();
    final initial = trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
    final palette = context.appColors;
    return Material(
      color: selected
          ? palette.primary.withValues(alpha: .12)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: selected ? palette.primary : palette.fill,
                foregroundColor: selected
                    ? Theme.of(context).colorScheme.onPrimary
                    : palette.ink,
                child: Text(initial),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (lastUsed)
                      Text(
                        'Dernier profil utilisé',
                        style: TextStyle(fontSize: 11, color: palette.muted),
                      ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? palette.primary : palette.muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
