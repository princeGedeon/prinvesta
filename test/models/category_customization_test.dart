import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prinvesta/models/finance_data.dart';
import 'package:prinvesta/views/settings/category_editor.dart';
import 'package:prinvesta/views/shell/destinations.dart';
import 'package:prinvesta/views/widgets/category_visuals.dart';

void main() {
  test('une catégorie personnalisée conserve son icône et sa couleur', () {
    final category = CategoryModel(
      id: 'custom-1',
      name: 'Loyer atelier',
      type: OperationType.expense,
      section: 'Fonctionnement',
      iconKey: 'home',
      colorValue: 0xFFAE7416,
    );
    final restored = CategoryModel.fromJson(category.toJson());
    expect(restored.iconKey, 'home');
    expect(restored.colorValue, 0xFFAE7416);

    final visual = categoryVisual(restored);
    expect(visual.icon, Icons.home_outlined);
    expect(visual.color, const Color(0xFFAE7416));
  });

  test('les anciennes catégories sans identité visuelle restent lisibles', () {
    final legacy = CategoryModel.fromJson({
      'id': 'legacy',
      'name': 'Loyer',
      'type': 'expense',
      'section': 'Charges fixes',
      'group': 'needs',
      'essential': true,
      'fixed': true,
      'titheEligible': false,
      'archived': false,
    });
    expect(legacy.iconKey, isEmpty);
    expect(legacy.colorValue, isNull);
    expect(categoryVisual(legacy).icon, Icons.home_work_outlined);
  });

  test('les rubriques par défaut suivent le profil courant', () {
    expect(
      categoryDefaultSection(
        ProfileKind.business,
        OperationType.expense,
        false,
      ),
      'Fonctionnement',
    );
    expect(
      categoryDefaultSection(ProfileKind.business, OperationType.income, false),
      'Recettes de l’entreprise',
    );
    expect(
      categoryDefaultSection(ProfileKind.personal, OperationType.expense, true),
      'Charges fixes',
    );
    expect(
      categoryDefaultSection(
        ProfileKind.personal,
        OperationType.expense,
        false,
      ),
      'Vie quotidienne',
    );
  });

  test('Planification et Charges fixes ont des repères visuels distincts', () {
    final planning = destinationVisual('/planning', Icons.event_note_outlined);
    final fixed = destinationVisual(
      '/commitments/fixedCharge',
      Icons.home_work_outlined,
    );
    expect(planning.icon, isNot(fixed.icon));
    expect(planning.color, isNot(fixed.color));
    expect(planning.icon, Icons.event_repeat_outlined);
    expect(fixed.icon, Icons.home_work_outlined);
  });
}
