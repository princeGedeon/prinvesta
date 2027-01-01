import 'package:material_ui/material_ui.dart';

const primaryDestinations = <({String path, String label, IconData icon})>[
  (path: '/', label: 'Accueil', icon: Icons.space_dashboard_outlined),
  (path: '/transactions', label: 'Journal', icon: Icons.receipt_long_outlined),
  (
    path: '/planning',
    label: 'Planification',
    icon: Icons.event_repeat_outlined,
  ),
  (
    path: '/accounts',
    label: 'Comptes',
    icon: Icons.account_balance_wallet_outlined,
  ),
];

const moreDestination = (
  path: '/more',
  label: 'Plus',
  icon: Icons.grid_view_outlined,
);

const appDestinations = <({String path, String label, IconData icon})>[
  (
    path: '/documents',
    label: 'Pièces et justificatifs',
    icon: Icons.folder_copy_outlined,
  ),
  (path: '/', label: 'Tableau de bord', icon: Icons.space_dashboard_outlined),
  (path: '/transactions', label: 'Journal', icon: Icons.receipt_long_outlined),
  (
    path: '/accounts',
    label: 'Comptes',
    icon: Icons.account_balance_wallet_outlined,
  ),
  (path: '/budgets', label: 'Budget mensuel', icon: Icons.donut_large_outlined),
  (
    path: '/planning',
    label: 'Planification',
    icon: Icons.event_repeat_outlined,
  ),
  (
    path: '/commitments/fixedCharge',
    label: 'Charges fixes',
    icon: Icons.home_work_outlined,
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

/// Identité visuelle compacte et distincte pour chaque outil. Elle évite de
/// confondre deux écrans proches comme Planification et Charges fixes.
class DestinationVisual {
  const DestinationVisual(this.icon, this.color);
  final IconData icon;
  final Color color;
}

DestinationVisual destinationVisual(String path, IconData fallback) {
  return switch (path) {
    '/' => const DestinationVisual(
      Icons.space_dashboard_outlined,
      Color(0xFF3159CE),
    ),
    '/transactions' => const DestinationVisual(
      Icons.receipt_long_outlined,
      Color(0xFFAE7416),
    ),
    '/planning' => const DestinationVisual(
      Icons.event_repeat_outlined,
      Color(0xFF7C5CC4),
    ),
    '/accounts' => const DestinationVisual(
      Icons.account_balance_wallet_outlined,
      Color(0xFF24745E),
    ),
    '/budgets' => const DestinationVisual(
      Icons.donut_large_outlined,
      Color(0xFF0E7490),
    ),
    '/commitments/fixedCharge' => const DestinationVisual(
      Icons.home_work_outlined,
      Color(0xFFD97706),
    ),
    '/documents' => const DestinationVisual(
      Icons.folder_copy_outlined,
      Color(0xFF0369A1),
    ),
    '/donations' => const DestinationVisual(
      Icons.volunteer_activism_outlined,
      Color(0xFF9333A8),
    ),
    '/family' => const DestinationVisual(
      Icons.people_outline,
      Color(0xFF0F766E),
    ),
    '/commitments/savingsGoal' => const DestinationVisual(
      Icons.savings_outlined,
      Color(0xFF15803D),
    ),
    '/commitments/tontine' => const DestinationVisual(
      Icons.handshake_outlined,
      Color(0xFF4F46E5),
    ),
    '/commitments/loan' => const DestinationVisual(
      Icons.call_made_outlined,
      Color(0xFF0E7490),
    ),
    '/commitments/debt' => const DestinationVisual(
      Icons.call_received_outlined,
      Color(0xFFB91C1C),
    ),
    '/review' => const DestinationVisual(
      Icons.insights_outlined,
      Color(0xFF24745E),
    ),
    '/reminders' => const DestinationVisual(
      Icons.notifications_none_outlined,
      Color(0xFFD9467A),
    ),
    '/import-export' => const DestinationVisual(
      Icons.import_export,
      Color(0xFF475569),
    ),
    '/settings' => const DestinationVisual(Icons.tune, Color(0xFF475569)),
    '/more' => const DestinationVisual(
      Icons.grid_view_outlined,
      Color(0xFF3159CE),
    ),
    _ => DestinationVisual(fallback, const Color(0xFF3159CE)),
  };
}
