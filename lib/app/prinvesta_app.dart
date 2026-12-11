import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/finance_controller.dart';
import '../controllers/reminder_controller.dart';
import '../controllers/session_controller.dart';
import '../models/finance_data.dart';
import 'app_router.dart';
import 'app_theme.dart';

class PrinvestaApp extends ConsumerStatefulWidget {
  const PrinvestaApp({super.key});
  @override
  ConsumerState<PrinvestaApp> createState() => _PrinvestaAppState();
}

class _PrinvestaAppState extends ConsumerState<PrinvestaApp>
    with WidgetsBindingObserver {
  DateTime _lastInteraction = DateTime.now();
  Timer? _timer;
  Future<void> _notifications = Future.value();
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
        if (data != null) _synchronize(data);
      }
    }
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
      if (data != null) _synchronize(data);
    });
    ref.listen(sessionControllerProvider, (previous, next) {
      if (previous?.value?.activeProfile?.id != next.value?.activeProfile?.id) {
        _lastInteraction = DateTime.now();
        ref.read(selectedMonthProvider.notifier).select(DateTime.now());
      }
    });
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
          theme: buildTheme(),
          routerConfig: ref.watch(routerProvider),
        ),
      ),
    );
  }
}
