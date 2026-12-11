import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prinvesta/app/app_theme.dart';
import 'package:prinvesta/views/widgets/sensitive_action_dialog.dart';

void main() {
  for (final cancelSecond in [false, true]) {
    testWidgets('annuler à l’étape ${cancelSecond ? 2 : 1} ne valide rien', (
      tester,
    ) async {
      var accepted = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  if (await confirmSensitiveAction(
                    context,
                    'Effacer ?',
                    'Le suivi sera vidé.',
                    phrase: 'REINITIALISER',
                  )) {
                    accepted++;
                  }
                },
                child: const Text('Action sensible'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Action sensible'));
      await tester.pumpAndSettle();
      if (cancelSecond) {
        await tester.tap(find.text('Continuer'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(accepted, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'saisie exacte ET reconnaissance obligatoires avant confirmation',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 700);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var accepted = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  if (await confirmSensitiveAction(
                    context,
                    'Effacer ?',
                    'Le suivi sera vidé.',
                    phrase: 'REINITIALISER',
                  )) {
                    accepted++;
                  }
                },
                child: const Text('Action sensible'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Action sensible'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      FilledButton confirmButton() => tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Confirmer définitivement'),
      );
      expect(confirmButton().onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'REINITIALISER');
      await tester.pump();
      expect(confirmButton().onPressed, isNull);
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();
      expect(confirmButton().onPressed, isNotNull);
      expect(accepted, 0);
      await tester.tap(find.text('Confirmer définitivement'));
      await tester.pumpAndSettle();
      expect(accepted, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
