import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../controllers/app_preferences_controller.dart';
import '../../controllers/finance_controller.dart';
import '../../controllers/reminder_controller.dart';
import '../../controllers/session_controller.dart';
import '../../core/formatters.dart';
import '../../models/app_preferences.dart';
import '../../services/finance_service.dart';
import '../transactions/transaction_editor.dart';
import '../widgets/page_widgets.dart';
import '../widgets/prinvesta_logo.dart';
import 'destinations.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.child, super.key});
  final Widget child;
  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _collapsed = false;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;
    final preferences =
        ref.watch(appPreferencesProvider).value ?? const AppPreferences();
    final path = GoRouterState.of(context).uri.path;
    final month = ref.watch(selectedMonthProvider);
    final title = path == '/more'
        ? 'Plus'
        : appDestinations.where((d) => d.path == path).firstOrNull?.label ??
              'Prinvesta';
    final warning = ref.watch(notificationWarningProvider);
    final topNavigation =
        wide && preferences.navigationLayout == NavigationLayout.topBar;
    final showSidebar = wide && !topNavigation;
    final compact =
        preferences.navigationLayout == NavigationLayout.compactSidebar ||
        (preferences.navigationLayout == NavigationLayout.collapsibleSidebar &&
            _collapsed);
    return Scaffold(
      appBar: wide
          ? null
          : AppBar(
              title: Text(path == '/' ? 'Prinvesta' : title),
              actions: _mobileActions(context, ref),
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (showSidebar)
              SizedBox(
                width: compact ? 76 : 246,
                child: _sidebar(context, ref, path, compact: compact),
              ),
            Expanded(
              child: Column(
                children: [
                  if (topNavigation)
                    _topNavigation(context, ref, path, preferences),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? 20 : 12,
                      vertical: wide ? 10 : 4,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      border: Border(
                        bottom: BorderSide(
                          color: Theme.of(context).dividerColor,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        if (showSidebar &&
                            preferences.navigationLayout ==
                                NavigationLayout.collapsibleSidebar)
                          IconButton(
                            tooltip: _collapsed
                                ? 'Déplier le menu'
                                : 'Replier le menu',
                            onPressed: () =>
                                setState(() => _collapsed = !_collapsed),
                            icon: Icon(
                              _collapsed ? Icons.menu_open : Icons.menu,
                              size: 20,
                            ),
                          ),
                        if (!topNavigation)
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          )
                        else
                          const Spacer(),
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
                          TextButton(
                            onPressed: () => ref
                                .read(selectedMonthProvider.notifier)
                                .select(DateTime.now()),
                            child: const Text('Ce mois-ci'),
                          ),
                          const SizedBox(width: 8),
                          _desktopActions(context, ref),
                        ],
                      ],
                    ),
                  ),
                  if (warning != null && wide)
                    Container(
                      color: Theme.of(context).colorScheme.tertiaryContainer,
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
                  Expanded(child: widget.child),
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
                '/planning' => 2,
                _ => 3,
              },
              onDestinationSelected: (index) => context.go(
                ['/', '/transactions', '/planning', '/more'][index],
              ),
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
                  icon: Icon(Icons.event_note_outlined),
                  label: 'Planifier',
                ),
                NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  label: 'Plus',
                ),
              ],
            ),
    );
  }

  Widget _topNavigation(
    BuildContext context,
    WidgetRef ref,
    String path,
    AppPreferences preferences,
  ) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
    ),
    child: Row(
      children: [
        const PrinvestaLogo(markSize: 30, textSize: 20),
        const SizedBox(width: 24),
        for (final item in primaryDestinations) ...[
          _topNavItem(context, path, item),
          const SizedBox(width: 4),
        ],
        _topNavItem(context, path, moreDestination),
        const Spacer(),
        if (!preferences.simpleMode)
          TextButton.icon(
            onPressed: () => context.go('/settings'),
            icon: const Icon(Icons.tune, size: 18),
            label: const Text('Réglages'),
          ),
      ],
    ),
  );

  Widget _topNavItem(
    BuildContext context,
    String path,
    ({String path, String label, IconData icon}) item,
  ) {
    final selected = path == item.path;
    return TextButton.icon(
      onPressed: () => context.go(item.path),
      icon: Icon(item.icon, size: 19),
      label: Text(item.label),
      style: TextButton.styleFrom(
        foregroundColor: selected
            ? AppColors.blue
            : Theme.of(context).colorScheme.onSurface,
        backgroundColor: selected
            ? AppColors.blue.withValues(alpha: 0.1)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  Widget _desktopActions(BuildContext context, WidgetRef ref) {
    final data = ref.watch(financeControllerProvider).value;
    final reminders = ref.watch(remindersProvider);
    final due = data == null
        ? 0
        : const FinanceService()
              .plannedInMonth(data, DateTime.now())
              .where((e) => !e.date.isAfter(DateTime.now()))
              .length;
    final count = reminders.length + due;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Ajouter une opération',
          onPressed: () => showTransactionEditor(context),
          icon: const Icon(Icons.add_circle_outline),
        ),
        Badge.count(
          count: count,
          isLabelVisible: count > 0,
          child: IconButton(
            tooltip: 'Rappels et échéances',
            onPressed: () => context.go('/reminders'),
            icon: const Icon(Icons.notifications_none_outlined),
          ),
        ),
        IconButton(
          tooltip: 'Changer de thème',
          onPressed: () => _cycleTheme(ref),
          icon: Icon(_themeIcon(context, ref)),
        ),
        PopupMenuButton<String>(
          tooltip: 'Session',
          onSelected: (value) => _sessionAction(context, ref, value),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'lock', child: Text('Verrouiller')),
            PopupMenuItem(value: 'logout', child: Text('Se déconnecter')),
          ],
          icon: const Icon(Icons.account_circle_outlined),
        ),
      ],
    );
  }

  List<Widget> _mobileActions(BuildContext context, WidgetRef ref) => [
    Badge.count(
      count: ref.watch(remindersProvider).length,
      isLabelVisible: ref.watch(remindersProvider).isNotEmpty,
      child: IconButton(
        tooltip: 'Rappels',
        onPressed: () => context.go('/reminders'),
        icon: const Icon(Icons.notifications_none_outlined),
      ),
    ),
    IconButton(
      tooltip: 'Changer de thème',
      onPressed: () => _cycleTheme(ref),
      icon: Icon(_themeIcon(context, ref)),
    ),
    PopupMenuButton<String>(
      tooltip: 'Session',
      onSelected: (value) => _sessionAction(context, ref, value),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'lock', child: Text('Verrouiller')),
        PopupMenuItem(value: 'logout', child: Text('Se déconnecter')),
      ],
    ),
  ];

  IconData _themeIcon(BuildContext context, WidgetRef ref) {
    final mode =
        ref.watch(appPreferencesProvider).value?.themeMode ?? ThemeMode.system;
    return switch (mode) {
      ThemeMode.system => Icons.brightness_auto_outlined,
      ThemeMode.light => Icons.light_mode_outlined,
      ThemeMode.dark => Icons.dark_mode_outlined,
    };
  }

  Future<void> _cycleTheme(WidgetRef ref) async {
    final current =
        ref.read(appPreferencesProvider).value?.themeMode ?? ThemeMode.system;
    final next = switch (current) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    await ref.read(appPreferencesProvider.notifier).setThemeMode(next);
  }

  Future<void> _sessionAction(
    BuildContext context,
    WidgetRef ref,
    String value,
  ) async {
    if (value == 'lock') {
      await perform(
        context,
        () => ref.read(sessionControllerProvider.notifier).lock(),
      );
      return;
    }
    if (!await confirm(
      context,
      'Se déconnecter de cet appareil ?',
      'La session enregistrée sera effacée. Vous devrez saisir votre mot de passe pour revenir.',
    )) {
      return;
    }
    if (context.mounted) {
      await ref.read(sessionControllerProvider.notifier).logout();
    }
  }

  Widget _sidebar(
    BuildContext context,
    WidgetRef ref,
    String path, {
    required bool compact,
    bool drawer = false,
  }) {
    final profile = ref.watch(sessionControllerProvider).value?.activeProfile;
    final surface = Theme.of(context).colorScheme.surface;
    return Container(
      decoration: BoxDecoration(
        color: surface,
        border: Border(
          right: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: compact
                ? const EdgeInsets.fromLTRB(12, 24, 12, 20)
                : const EdgeInsets.fromLTRB(23, 26, 20, 20),
            child: compact
                ? const Center(child: PrinvestaLogo(markSize: 32))
                : const PrinvestaLogo(markSize: 34, textSize: 22),
          ),
          if (!compact)
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 20, 18),
              child: Text(
                'Mes finances, en confiance.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12),
              children: [
                for (final d in [...primaryDestinations, moreDestination])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Tooltip(
                      message: compact ? d.label : null,
                      child: ListTile(
                        selected: path == d.path,
                        selectedTileColor: AppColors.blue.withValues(
                          alpha: Theme.of(context).brightness == Brightness.dark
                              ? 0.22
                              : 0.1,
                        ),
                        selectedColor: AppColors.blue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                        dense: true,
                        contentPadding: compact
                            ? EdgeInsets.zero
                            : const EdgeInsets.symmetric(horizontal: 16),
                        minLeadingWidth: 24,
                        leading: Icon(d.icon, size: 20),
                        title: compact
                            ? null
                            : Text(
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
                  ),
              ],
            ),
          ),
          Divider(color: Theme.of(context).dividerColor),
          Padding(
            padding: EdgeInsets.all(compact ? 10 : 14),
            child: compact
                ? IconButton(
                    tooltip: 'Verrouiller le profil',
                    onPressed: () => perform(
                      context,
                      () => ref.read(sessionControllerProvider.notifier).lock(),
                    ),
                    icon: const Icon(Icons.lock_outline, size: 20),
                  )
                : Row(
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
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Verrouiller le profil',
                        onPressed: () => perform(
                          context,
                          () => ref
                              .read(sessionControllerProvider.notifier)
                              .lock(),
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
