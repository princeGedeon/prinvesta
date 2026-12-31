import 'package:material_ui/material_ui.dart';

const primaryDestinations = <({String path, String label, IconData icon})>[
  (path: '/', label: 'Accueil', icon: Icons.space_dashboard_outlined),
  (path: '/transactions', label: 'Journal', icon: Icons.receipt_long_outlined),
  (path: '/planning', label: 'Planification', icon: Icons.event_note_outlined),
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
  (path: '/planning', label: 'Planification', icon: Icons.event_note_outlined),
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
