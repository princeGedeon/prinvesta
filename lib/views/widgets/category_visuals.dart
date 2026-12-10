import 'package:material_ui/material_ui.dart';

import '../../models/finance_data.dart';

/// Logo et couleur associés à une rubrique ou à une catégorie.
class CategoryVisual {
  const CategoryVisual(this.icon, this.color);

  final IconData icon;
  final Color color;
}

/// Donne une identité visuelle stable aux rubriques, même quand
/// l'utilisateur renomme ses catégories.
CategoryVisual categoryVisual(CategoryModel category) {
  final name = category.name.toLowerCase();
  final section = category.section.toLowerCase();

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
    return const CategoryVisual(Icons.trending_up, Color(0xFF16805B));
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
