import 'package:material_ui/material_ui.dart';

import '../../models/finance_data.dart';

/// Logo et couleur associés à une rubrique ou à une catégorie.
class CategoryVisual {
  const CategoryVisual(this.icon, this.color);

  final IconData icon;
  final Color color;
}

/// Choix d'icônes proposés pour personnaliser les catégories.
class CategoryIconOption {
  const CategoryIconOption(this.key, this.label, this.icon);

  final String key, label;
  final IconData icon;
}

const categoryIconOptions = <CategoryIconOption>[
  CategoryIconOption('home', 'Logement', Icons.home_outlined),
  CategoryIconOption('receipt', 'Facture', Icons.receipt_long_outlined),
  CategoryIconOption('basket', 'Courses', Icons.shopping_basket_outlined),
  CategoryIconOption('cart', 'Achat', Icons.shopping_bag_outlined),
  CategoryIconOption('car', 'Véhicule', Icons.directions_car_outlined),
  CategoryIconOption('fuel', 'Carburant', Icons.local_gas_station_outlined),
  CategoryIconOption('health', 'Santé', Icons.health_and_safety_outlined),
  CategoryIconOption('family', 'Famille', Icons.family_restroom),
  CategoryIconOption('gift', 'Cadeau', Icons.card_giftcard_outlined),
  CategoryIconOption('charity', 'Don', Icons.volunteer_activism_outlined),
  CategoryIconOption('savings', 'Épargne', Icons.savings_outlined),
  CategoryIconOption('handshake', 'Prêt', Icons.handshake_outlined),
  CategoryIconOption('wallet', 'Dette', Icons.account_balance_wallet_outlined),
  CategoryIconOption('work', 'Travail', Icons.work_outline),
  CategoryIconOption('team', 'Équipe', Icons.groups_2_outlined),
  CategoryIconOption('briefcase', 'Entreprise', Icons.business_center_outlined),
  CategoryIconOption('store', 'Commerce', Icons.storefront_outlined),
  CategoryIconOption('chart', 'Revenu', Icons.trending_up),
  CategoryIconOption('bank', 'Banque', Icons.account_balance_outlined),
  CategoryIconOption('tax', 'Impôt', Icons.account_balance_outlined),
  CategoryIconOption('phone', 'Téléphone', Icons.phone_iphone_outlined),
  CategoryIconOption('bolt', 'Énergie', Icons.bolt_outlined),
  CategoryIconOption('water', 'Eau', Icons.water_drop_outlined),
  CategoryIconOption('shield', 'Assurance', Icons.shield_outlined),
  CategoryIconOption('tools', 'Matériel', Icons.handyman_outlined),
  CategoryIconOption('truck', 'Transport', Icons.local_shipping_outlined),
  CategoryIconOption('project', 'Projet', Icons.architecture_outlined),
  CategoryIconOption('school', 'Formation', Icons.school_outlined),
  CategoryIconOption('leisure', 'Loisirs', Icons.celebration_outlined),
  CategoryIconOption('travel', 'Voyage', Icons.luggage_outlined),
  CategoryIconOption('warning', 'Imprévu', Icons.warning_amber_rounded),
  CategoryIconOption('transfer', 'Transfert', Icons.swap_horiz_rounded),
  CategoryIconOption('spa', 'Personnel', Icons.spa_outlined),
  CategoryIconOption('category', 'Autre', Icons.category_outlined),
];

const categoryColorChoices = <int>[
  0xFF16805B,
  0xFF24745E,
  0xFF0F766E,
  0xFF0369A1,
  0xFF0E7490,
  0xFF2563EB,
  0xFF3159CE,
  0xFF4F46E5,
  0xFF7C3AED,
  0xFF9333A8,
  0xFFD9467A,
  0xFFB91C1C,
  0xFFDC3C50,
  0xFFB63F48,
  0xFFAE7416,
  0xFFD97706,
  0xFFEA8A2A,
  0xFF475569,
];

CategoryIconOption? categoryIconOption(String key) {
  for (final option in categoryIconOptions) {
    if (option.key == key) return option;
  }
  return null;
}

IconData categoryIcon(String key) =>
    categoryIconOption(key)?.icon ?? Icons.category_outlined;

/// Donne une identité visuelle stable aux rubriques, même quand
/// l'utilisateur renomme ses catégories. Les choix explicites (icône et
/// couleur) priment sur la déduction automatique.
CategoryVisual categoryVisual(CategoryModel category) {
  final automatic = _automaticVisual(category);
  final icon = category.iconKey.isEmpty
      ? automatic.icon
      : categoryIcon(category.iconKey);
  final color = category.colorValue == null
      ? automatic.color
      : Color(category.colorValue!);
  return CategoryVisual(icon, color);
}

CategoryVisual _automaticVisual(CategoryModel category) {
  final name = category.name.toLowerCase();
  final section = category.section.toLowerCase();
  final business =
      section.contains('entreprise') ||
      section.contains('équipe') ||
      section.contains('fonctionnement') ||
      section.contains('activité') ||
      section.contains('recettes');

  if (category.type == OperationType.income) {
    if (name.contains('salaire')) {
      return const CategoryVisual(Icons.work_outline, Color(0xFF16805B));
    }
    if (name.contains('loyer')) {
      return const CategoryVisual(Icons.home_work_outlined, Color(0xFF16805B));
    }
    if (name.contains('cadeau')) {
      return const CategoryVisual(Icons.card_giftcard, Color(0xFF16805B));
    }
    if (business || name.contains('vente') || name.contains('client')) {
      return const CategoryVisual(Icons.storefront_outlined, Color(0xFF16805B));
    }
    return const CategoryVisual(Icons.trending_up, Color(0xFF16805B));
  }

  if (section.contains('équipe') || section.contains('personnel') && business) {
    return const CategoryVisual(Icons.groups_2_outlined, Color(0xFF4F46E5));
  }
  if (section.contains('fonctionnement')) {
    if (name.contains('loyer') || name.contains('local')) {
      return const CategoryVisual(Icons.home_work_outlined, Color(0xFF2563EB));
    }
    if (name.contains('électricité') || name.contains('énergie')) {
      return const CategoryVisual(Icons.bolt_outlined, Color(0xFFD97706));
    }
    if (name.contains('eau')) {
      return const CategoryVisual(Icons.water_drop_outlined, Color(0xFF0E7490));
    }
    if (name.contains('téléphone') || name.contains('internet')) {
      return const CategoryVisual(
        Icons.phone_iphone_outlined,
        Color(0xFF0369A1),
      );
    }
    if (name.contains('assurance')) {
      return const CategoryVisual(Icons.shield_outlined, Color(0xFF0F766E));
    }
    if (name.contains('banque')) {
      return const CategoryVisual(
        Icons.account_balance_outlined,
        Color(0xFF475569),
      );
    }
    return const CategoryVisual(Icons.receipt_long_outlined, Color(0xFF2563EB));
  }
  if (section.contains('activité') ||
      section.contains('projet') ||
      name.contains('fournisseur') ||
      name.contains('sous-traitance')) {
    if (name.contains('impôt') || name.contains('taxe')) {
      return const CategoryVisual(
        Icons.account_balance_outlined,
        Color(0xFFAE7416),
      );
    }
    if (name.contains('matériel') || name.contains('équipement')) {
      return const CategoryVisual(Icons.handyman_outlined, Color(0xFF475569));
    }
    if (name.contains('déplacement')) {
      return const CategoryVisual(
        Icons.directions_car_outlined,
        Color(0xFF0E7490),
      );
    }
    if (name.contains('marketing')) {
      return const CategoryVisual(Icons.campaign_outlined, Color(0xFFD9467A));
    }
    return const CategoryVisual(Icons.work_outline, Color(0xFF3159CE));
  }
  if (name.contains('loyer')) {
    return const CategoryVisual(Icons.home_work_outlined, Color(0xFF2563EB));
  }
  if (section.contains('charge')) {
    return const CategoryVisual(Icons.receipt_long_outlined, Color(0xFF2563EB));
  }
  if (section.contains('quotidien')) {
    return const CategoryVisual(
      Icons.shopping_basket_outlined,
      Color(0xFFEA8A2A),
    );
  }
  if (section.contains('mobilit')) {
    return const CategoryVisual(
      Icons.directions_car_outlined,
      Color(0xFF0E7490),
    );
  }
  if (section.contains('sant')) {
    return const CategoryVisual(
      Icons.health_and_safety_outlined,
      Color(0xFFDC3C50),
    );
  }
  if (section.contains('personnel')) {
    return const CategoryVisual(Icons.spa_outlined, Color(0xFF9333A8));
  }
  if (section.contains('loisir')) {
    return const CategoryVisual(Icons.celebration_outlined, Color(0xFFD9467A));
  }
  if (section.contains('impr')) {
    return const CategoryVisual(Icons.warning_amber_rounded, Color(0xFFD97706));
  }
  if (category.type == OperationType.donation || section.contains('don')) {
    return const CategoryVisual(
      Icons.volunteer_activism_outlined,
      Color(0xFF7C3AED),
    );
  }
  if (category.type == OperationType.family || section.contains('famille')) {
    return const CategoryVisual(Icons.family_restroom, Color(0xFF0F766E));
  }
  if (category.type == OperationType.savings || section.contains('pargne')) {
    return const CategoryVisual(Icons.savings_outlined, Color(0xFF15803D));
  }
  if (category.type.name.contains('tontine') || section.contains('tontine')) {
    return const CategoryVisual(Icons.groups_2_outlined, Color(0xFF4F46E5));
  }
  if (category.type == OperationType.loan ||
      category.type == OperationType.loanRepayment ||
      section.contains('prêt')) {
    return const CategoryVisual(Icons.handshake_outlined, Color(0xFF0369A1));
  }
  if (category.type == OperationType.borrowing ||
      category.type == OperationType.debtRepayment ||
      section.contains('dette')) {
    return const CategoryVisual(
      Icons.account_balance_wallet_outlined,
      Color(0xFFB91C1C),
    );
  }
  if (category.type == OperationType.transfer) {
    return const CategoryVisual(Icons.swap_horiz_rounded, Color(0xFF475569));
  }

  return switch (category.type) {
    OperationType.income => const CategoryVisual(
      Icons.trending_up,
      Color(0xFF16805B),
    ),
    OperationType.expense => const CategoryVisual(
      Icons.shopping_bag_outlined,
      Color(0xFF2563EB),
    ),
    OperationType.donation => const CategoryVisual(
      Icons.volunteer_activism_outlined,
      Color(0xFF7C3AED),
    ),
    OperationType.family => const CategoryVisual(
      Icons.family_restroom,
      Color(0xFF0F766E),
    ),
    OperationType.savings => const CategoryVisual(
      Icons.savings_outlined,
      Color(0xFF15803D),
    ),
    OperationType.transfer => const CategoryVisual(
      Icons.swap_horiz_rounded,
      Color(0xFF475569),
    ),
    _ => const CategoryVisual(Icons.category_outlined, Color(0xFF64748B)),
  };
}
