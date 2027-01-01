import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/app_preferences_controller.dart';
import '../controllers/finance_controller.dart';
import '../controllers/reminder_controller.dart';
import '../controllers/session_controller.dart';
import '../models/app_preferences.dart';
import '../models/finance_data.dart';
import '../views/onboarding/welcome_guide.dart';
import 'app_router.dart';
import 'app_theme.dart';
import 'adaptive_display.dart';

class PrinvestaApp extends ConsumerStatefulWidget {
  const PrinvestaApp({super.key});
  @override
  ConsumerState<PrinvestaApp> createState() => _PrinvestaAppState();
}

class _PrinvestaAppState extends ConsumerState<PrinvestaApp>
    with WidgetsBindingObserver {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  DateTime _lastInteraction = DateTime.now();
  Timer? _timer;
  Future<void> _notifications = Future.value();
  Future<void> _planningSync = Future.value();
  int _revision = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      final session = ref.read(sessionControllerProvider).value;
      if (session != null &&
          session.unlocked &&
          !session.staySignedIn &&
          DateTime.now().difference(_lastInteraction) >=
              const Duration(minutes: 10)) {
        unawaited(ref.read(sessionControllerProvider.notifier).lock());
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final session = ref.read(sessionControllerProvider).value;
      if (session != null &&
          session.unlocked &&
          !session.staySignedIn &&
          DateTime.now().difference(_lastInteraction) >=
              const Duration(minutes: 10)) {
        unawaited(ref.read(sessionControllerProvider.notifier).lock());
      } else {
        ref.invalidate(remindersProvider);
        final data = ref.read(financeControllerProvider).value;
        if (data != null) {
          _synchronize(data);
          _autoPostPlanning();
        }
      }
    }
  }

  void _autoPostPlanning() {
    _planningSync = _planningSync.then((_) async {
      if (!mounted) return;
      final data = ref.read(financeControllerProvider).value;
      if (data == null) return;
      try {
        final posted = await ref
            .read(financeControllerProvider.notifier)
            .syncPlannedOperations();
        if (mounted && posted > 0) {
          _messengerKey.currentState?.showSnackBar(
            SnackBar(
              content: Text(
                posted == 1
                    ? '1 échéance automatique a été comptabilisée.'
                    : '$posted échéances automatiques ont été comptabilisées.',
              ),
            ),
          );
        }
      } catch (_) {
        // Une erreur de synchronisation ne doit pas bloquer l'ouverture.
      }
    });
  }

  void _synchronize(FinanceData data) {
    final revision = ++_revision;
    _notifications = _notifications.then((_) async {
      if (!mounted || revision != _revision) return;
      try {
        final warning = await ref
            .read(notificationServiceProvider)
            .synchronize(data);
        if (mounted && revision == _revision) {
          ref.read(notificationWarningProvider.notifier).set(warning);
        }
      } catch (_) {
        if (mounted && revision == _revision) {
          ref
              .read(notificationWarningProvider.notifier)
              .set(
                'La programmation système a échoué. Vos échéances restent disponibles dans le centre de rappels.',
              );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(financeControllerProvider, (_, next) {
      final data = next.value;
      if (data != null) {
        _synchronize(data);
        _autoPostPlanning();
      }
    });
    ref.listen(sessionControllerProvider, (previous, next) {
      if (previous?.value?.activeProfile?.id != next.value?.activeProfile?.id) {
        _lastInteraction = DateTime.now();
        ref.read(selectedMonthProvider.notifier).select(DateTime.now());
      }
    });
    final preferencesAsync = ref.watch(appPreferencesProvider);
    final preferences = preferencesAsync.value ?? const AppPreferences();
    final showGuide = preferencesAsync.hasValue && !preferences.onboardingSeen;
    return Listener(
      onPointerDown: (_) => _lastInteraction = DateTime.now(),
      onPointerSignal: (_) => _lastInteraction = DateTime.now(),
      child: Focus(
        onKeyEvent: (_, _) {
          _lastInteraction = DateTime.now();
          return KeyEventResult.ignored;
        },
        child: MaterialApp.router(
          title: 'Prinvesta',
          debugShowCheckedModeBanner: false,
          builder: (context, child) => AdaptiveDisplay(
            scale: preferences.interfaceScale,
            child: Stack(
              fit: StackFit.expand,
              children: [
                child ?? const SizedBox.shrink(),
                if (showGuide)
                  WelcomeGuide(
                    onDone: () => unawaited(
                      ref
                          .read(appPreferencesProvider.notifier)
                          .completeOnboarding(),
                    ),
                  ),
              ],
            ),
          ),
          scaffoldMessengerKey: _messengerKey,
          theme: buildTheme(
            motif: preferences.motif,
            motifIntensity: preferences.motifIntensity,
            preset: preferences.themePreset,
            customPrimary: preferences.customPrimary,
            customAccent: preferences.customAccent,
            customBackground: preferences.customBackground,
          ),
          darkTheme: buildTheme(
            motif: preferences.motif,
            motifIntensity: preferences.motifIntensity,
            brightness: Brightness.dark,
            preset: preferences.themePreset,
            customPrimary: preferences.customPrimary,
            customAccent: preferences.customAccent,
            customBackground: preferences.customBackground,
          ),
          themeMode: preferences.themeMode,
          routerConfig: ref.watch(routerProvider),
        ),
      ),
    );
  }
}
