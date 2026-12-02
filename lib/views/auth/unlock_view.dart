import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../controllers/session_controller.dart';
import '../widgets/page_widgets.dart';
import '../widgets/prinvesta_logo.dart';

class UnlockView extends ConsumerStatefulWidget {
  const UnlockView({super.key});
  @override
  ConsumerState<UnlockView> createState() => _UnlockViewState();
}

class _UnlockViewState extends ConsumerState<UnlockView> {
  final _password = TextEditingController();
  String? _profile, _error;
  bool _busy = false, _visible = false;
  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    final profiles = ref.read(sessionControllerProvider).requireValue.profiles;
    if (profiles.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .unlock(
            profiles.firstWhere((p) => p.id == (_profile ?? profiles.first.id)),
            _password.text,
          );
    } catch (e) {
      if (mounted)
        setState(() {
          _busy = false;
          _error = e.toString().replaceFirst('FormatException: ', '');
        });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 470),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: PrinvestaLogo(markSize: 56, textSize: 34)),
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
                            ] else ...[
                              DropdownButtonFormField<String>(
                                initialValue:
                                    _profile ?? session.profiles.first.id,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Profil',
                                ),
                                items: session.profiles
                                    .map(
                                      (p) => DropdownMenuItem(
                                        value: p.id,
                                        child: Text(
                                          p.name,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: _busy ? null : (v) => _profile = v,
                              ),
                              TextField(
                                controller: _password,
                                obscureText: !_visible,
                                enabled: !_busy,
                                onSubmitted: (_) => _busy ? null : _unlock(),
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
                              if (_error != null)
                                InfoBanner(_error!, warning: true),
                              FilledButton(
                                onPressed: _busy ? null : _unlock,
                                child: Text(
                                  _busy ? 'Déchiffrement…' : 'Déverrouiller',
                                ),
                              ),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => context.go('/setup'),
                                child: const Text('Créer un autre profil'),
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
