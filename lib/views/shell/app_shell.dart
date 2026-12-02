import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../controllers/finance_controller.dart';
import '../../controllers/session_controller.dart';
import '../../core/formatters.dart';
import '../widgets/page_widgets.dart';
import '../widgets/prinvesta_logo.dart';

const _destinations = <({String path, String label, IconData icon})>[
  (path: '/', label: 'Tableau de bord', icon: Icons.space_dashboard_outlined),
  (path: '/transactions', label: 'Journal', icon: Icons.receipt_long_outlined),
  (
    path: '/accounts',
    label: 'Comptes',
    icon: Icons.account_balance_wallet_outlined,
  ),
  (
    path: '/budgets',
    label: 'Budgets et enveloppes',
    icon: Icons.donut_large_outlined,
  ),
  (
    path: '/commitments/fixedCharge',
    label: 'Charges fixes',
    icon: Icons.home_outlined,
  ),
  (
    path: '/donations',
    label: 'Dîme et dons',
    icon: Icons.volunteer_activism_outlined,
  ),
  (path: '/family', label: 'Famille', icon: Icons.people_outline),
  (
    path: '/commitments/savingsGoal',
    label: 'Épargne et projets',
    icon: Icons.savings_outlined,
  ),
  (
    path: '/commitments/tontine',
    label: 'Tontines',
    icon: Icons.handshake_outlined,
  ),
  (
    path: '/commitments/loan',
    label: 'Prêts accordés',
    icon: Icons.call_made_outlined,
  ),
  (
    path: '/commitments/debt',
    label: 'Dettes',
    icon: Icons.call_received_outlined,
  ),
  (path: '/review', label: 'Bilan mensuel', icon: Icons.insights_outlined),
  (
    path: '/reminders',
    label: 'Rappels',
    icon: Icons.notifications_none_outlined,
  ),
  (
    path: '/import-export',
    label: 'Importer et exporter',
    icon: Icons.import_export,
  ),
  (path: '/settings', label: 'Paramètres', icon: Icons.tune),
];

class AppShell extends ConsumerWidget {
  const AppShell({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = MediaQuery.sizeOf(context).width >= 1080;
    final path = GoRouterState.of(context).uri.path;
    final month = ref.watch(selectedMonthProvider);
    final title =
        _destinations.where((d) => d.path == path).firstOrNull?.label ??
        'Prinvesta';
    final warning = ref.watch(notificationWarningProvider);
    return Scaffold(
      appBar: wide
          ? null
          : AppBar(
              title: Text(title),
              actions: [
                IconButton(
                  tooltip: 'Verrouiller',
                  onPressed: () => perform(
                    context,
                    () => ref.read(sessionControllerProvider.notifier).lock(),
                  ),
                  icon: const Icon(Icons.lock_outline),
                ),
              ],
            ),
      drawer: wide
          ? null
          : Drawer(
              width: 290,
              child: _sidebar(context, ref, path, drawer: true),
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (wide) SizedBox(width: 246, child: _sidebar(context, ref, path)),
            Expanded(
              child: Column(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? 28 : 12,
                      vertical: wide ? 18 : 8,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                    child: Row(
                      children: [
                        if (wide) ...[
                          Expanded(
                            child: Text(
                              title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          const Text(
                            'Période',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        IconButton(
                          tooltip: 'Mois précédent',
                          onPressed: () =>
                              ref.read(selectedMonthProvider.notifier).move(-1),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        ExpandedOrFixed(
                          expand: !wide,
                          child: TextButton(
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: month,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                                helpText:
                                    'Choisir une date dans le mois à afficher',
                              );
                              if (date != null)
                                ref
                                    .read(selectedMonthProvider.notifier)
                                    .select(date);
                            },
                            child: Text(
                              monthLabel(month),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Mois suivant',
                          onPressed: () =>
                              ref.read(selectedMonthProvider.notifier).move(1),
                          icon: const Icon(Icons.chevron_right),
                        ),
                        if (wide) ...[
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => ref
                                .read(selectedMonthProvider.notifier)
                                .select(DateTime.now()),
                            child: const Text('Ce mois-ci'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (warning != null && wide)
                    Container(
                      color: const Color(0xFFFFF3DB),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 8,
                      ),
                      child: Text(
                        warning,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: switch (path) {
                '/transactions' => 1,
                '/budgets' => 2,
                '/reminders' => 3,
                _ => 0,
              },
              onDestinationSelected: (index) => context.go(
                ['/', '/transactions', '/budgets', '/reminders'][index],
              ),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.space_dashboard_outlined),
                  label: 'Accueil',
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  label: 'Journal',
                ),
                NavigationDestination(
                  icon: Icon(Icons.donut_large_outlined),
                  label: 'Budgets',
                ),
                NavigationDestination(
                  icon: Icon(Icons.notifications_none),
                  label: 'Rappels',
                ),
              ],
            ),
    );
  }

  Widget _sidebar(
    BuildContext context,
    WidgetRef ref,
    String path, {
    bool drawer = false,
  }) {
    final profile = ref.watch(sessionControllerProvider).value?.activeProfile;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(23, 26, 20, 20),
            child: PrinvestaLogo(markSize: 34, textSize: 22),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 20, 18),
            child: Text(
              'Mes finances, en confiance.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final d in _destinations)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: ListTile(
                      selected: path == d.path,
                      selectedTileColor: const Color(0xFFEAF0FF),
                      selectedColor: AppColors.blue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                      dense: true,
                      minLeadingWidth: 24,
                      leading: Icon(d.icon, size: 20),
                      title: Text(
                        d.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: path == d.path
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      onTap: () {
                        if (drawer) Navigator.pop(context);
                        context.go(d.path);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(
                  Icons.shield_outlined,
                  color: AppColors.green,
                  size: 23,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile?.name ?? 'Espace privé',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const Text(
                        'Stockage local chiffré',
                        style: TextStyle(color: AppColors.muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Verrouiller le profil',
                  onPressed: () => perform(
                    context,
                    () => ref.read(sessionControllerProvider.notifier).lock(),
                  ),
                  icon: const Icon(Icons.lock_outline, size: 20),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ExpandedOrFixed extends StatelessWidget {
  const ExpandedOrFixed({required this.expand, required this.child, super.key});
  final bool expand;
  final Widget child;
  @override
  Widget build(BuildContext context) => expand ? Expanded(child: child) : child;
}
