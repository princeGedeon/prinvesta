import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../controllers/reminder_controller.dart';
import '../controllers/session_controller.dart';
import '../models/enums.dart';
import '../views/accounts/accounts_view.dart';
import '../views/auth/setup_view.dart';
import '../views/auth/unlock_view.dart';
import '../views/budgets/budgets_view.dart';
import '../views/commitments/commitments_view.dart';
import '../views/dashboard/dashboard_view.dart';
import '../views/donations/donations_view.dart';
import '../views/documents/documents_view.dart';
import '../views/family/family_view.dart';
import '../views/import_export/import_export_view.dart';
import '../views/planning/planning_view.dart';
import '../views/reminders/reminders_view.dart';
import '../views/review/review_view.dart';
import '../views/settings/settings_view.dart';
import '../views/shell/app_shell.dart';
import '../views/shell/more_view.dart';
import '../views/transactions/transactions_view.dart';

class _RouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref.listen(sessionControllerProvider, (_, _) => refresh.refresh());
  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final unlocked =
          ref.read(sessionControllerProvider).value?.unlocked ?? false;
      final isAuth = ['/unlock', '/setup'].contains(state.uri.path);
      if (!unlocked && !isAuth) return '/unlock';
      if (unlocked && isAuth) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/unlock', builder: (_, _) => const UnlockView()),
      GoRoute(path: '/setup', builder: (_, _) => const SetupView()),
      ShellRoute(
        builder: (_, _, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/', builder: (_, _) => const DashboardView()),
          GoRoute(path: '/more', builder: (_, _) => const MoreView()),
          GoRoute(path: '/documents', builder: (_, _) => const DocumentsView()),
          GoRoute(
            path: '/transactions',
            builder: (_, _) => const TransactionsView(),
          ),
          GoRoute(path: '/accounts', builder: (_, _) => const AccountsView()),
          GoRoute(path: '/budgets', builder: (_, _) => const BudgetsView()),
          GoRoute(path: '/planning', builder: (_, _) => const PlanningView()),
          GoRoute(path: '/donations', builder: (_, _) => const DonationsView()),
          GoRoute(path: '/family', builder: (_, _) => const FamilyView()),
          GoRoute(
            path: '/commitments/:type',
            builder: (_, state) => CommitmentsView(
              type: CommitmentType.values.firstWhere(
                (e) => e.name == state.pathParameters['type'],
                orElse: () => CommitmentType.fixedCharge,
              ),
            ),
          ),
          GoRoute(path: '/review', builder: (_, _) => const ReviewView()),
          GoRoute(path: '/reminders', builder: (_, _) => const RemindersView()),
          GoRoute(
            path: '/import-export',
            builder: (_, _) => const ImportExportView(),
          ),
          GoRoute(path: '/settings', builder: (_, _) => const SettingsView()),
        ],
      ),
    ],
  );
  ref.read(notificationServiceProvider).onOpen = (route) => router.go(route);
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
