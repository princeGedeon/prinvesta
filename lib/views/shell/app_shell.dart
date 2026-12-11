import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../controllers/finance_controller.dart';
import '../../controllers/session_controller.dart';
import '../../core/formatters.dart';
import '../widgets/page_widgets.dart';
import '../widgets/prinvesta_logo.dart';
import 'destinations.dart';

class AppShell extends ConsumerWidget {
  const AppShell({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;
    final path = GoRouterState.of(context).uri.path;
    final month = ref.watch(selectedMonthProvider);
    final title = path == '/more'
        ? 'Plus'
        : appDestinations.where((d) => d.path == path).firstOrNull?.label ??
              'Prinvesta';
    final warning = ref.watch(notificationWarningProvider);
    return Scaffold(
      appBar: wide
          ? null
          : AppBar(
              title: Text(path == '/' ? 'Prinvesta' : title),
              actions: [
                IconButton(
                  tooltip: 'Verrouiller',
                  onPressed: () => perform(
                    context,
                    () => ref.read(sessionControllerProvider.notifier).lock(),
                  ),
                  icon: const Icon(Icons.lock_outline),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Session',
                  onSelected: (value) async {
                    if (value == 'logout') {
                      if (!await confirm(
                        context,
                        'Se déconnecter de cet appareil ?',
                        'La session enregistrée sera effacée. Vous devrez saisir votre mot de passe pour revenir.',
                      )) {
                        return;
                      }
                      if (context.mounted) {
                        await ref
                            .read(sessionControllerProvider.notifier)
                            .logout();
                      }
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'logout',
                      child: Text('Se déconnecter'),
                    ),
                  ],
                ),
              ],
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
                              if (date != null) {
                                ref
                                    .read(selectedMonthProvider.notifier)
                                    .select(date);
                              }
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
                '/' => 0,
                '/transactions' => 1,
                _ => 2,
              },
              onDestinationSelected: (index) =>
                  context.go(['/', '/transactions', '/more'][index]),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.space_dashboard_outlined),
                  label: 'Accueil',
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  label: 'Opérations',
                ),
                NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  label: 'Plus',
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
                for (final d in appDestinations)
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
