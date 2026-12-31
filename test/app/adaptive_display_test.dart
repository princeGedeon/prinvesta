import 'package:flutter_test/flutter_test.dart';
import 'package:prinvesta/app/adaptive_display.dart';
import 'package:prinvesta/models/app_preferences.dart';

void main() {
  test('l’échelle automatique agrandit les grands écrans de bureau', () {
    expect(interfaceScaleFor(1280, InterfaceScale.automatic, desktop: true), 1);
    expect(
      interfaceScaleFor(1920, InterfaceScale.automatic, desktop: true),
      1.15,
    );
    expect(
      interfaceScaleFor(2560, InterfaceScale.automatic, desktop: true),
      1.4,
    );
    expect(interfaceScaleFor(3840, InterfaceScale.automatic, desktop: true), 2);
  });

  test('mobile et tablettes ne sont jamais agrandis automatiquement', () {
    expect(
      interfaceScaleFor(3840, InterfaceScale.automatic, desktop: false),
      1,
    );
  });

  test(
    'les modes manuels agrandissent textes, contrôles et icônes ensemble',
    () {
      expect(
        interfaceScaleFor(1280, InterfaceScale.standard, desktop: true),
        1,
      );
      expect(
        interfaceScaleFor(1280, InterfaceScale.large, desktop: true),
        1.25,
      );
      expect(
        interfaceScaleFor(1280, InterfaceScale.television, desktop: true),
        1.5,
      );
      expect(
        interfaceScaleFor(3840, InterfaceScale.television, desktop: true),
        2,
      );
    },
  );
}
