import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prinvesta/app/app_theme.dart';
import 'package:prinvesta/views/onboarding/welcome_guide.dart';
import 'package:prinvesta/views/widgets/context_help.dart';

void main() {
  test('les infobulles d’aide tiennent en une phrase courte', () {
    for (final topic in helpTopics.values) {
      expect(topic.summary, isNotEmpty, reason: topic.title);
      expect(topic.summary.length, lessThanOrEqualTo(88), reason: topic.title);
      expect(topic.summary.contains('\n'), isFalse, reason: topic.title);
    }
  });

  testWidgets('le guide d’accueil se parcourt puis se ferme', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: WelcomeGuide(onDone: () => done = true),
      ),
    );
    expect(find.text('Bienvenue sur Prinvesta'), findsOneWidget);
    expect(find.text('1 / 4'), findsOneWidget);
    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Notez ce qui est réel'), findsOneWidget);
    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Prévoyez sans confondre'), findsOneWidget);
    expect(find.text('Je paie aujourd’hui'), findsOneWidget);
    expect(find.text('Journal'), findsOneWidget);
    expect(find.text('Planification'), findsOneWidget);
    expect(find.text('Charges fixes'), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);
    expect(
      find.text(
        'Astuce : créez la fiche, puis liez chaque paiement depuis Journal.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Protégez et partagez'), findsOneWidget);
    await tester.tap(find.text('Commencer'));
    await tester.pumpAndSettle();
    expect(done, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('le guide peut être passé immédiatement', (tester) async {
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: WelcomeGuide(onDone: () => done = true),
      ),
    );
    await tester.tap(find.text('Passer'));
    await tester.pumpAndSettle();
    expect(done, isTrue);
    expect(tester.takeException(), isNull);
  });
}
