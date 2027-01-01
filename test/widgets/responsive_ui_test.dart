import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prinvesta/app/app_theme.dart';
import 'package:prinvesta/controllers/app_preferences_controller.dart';
import 'package:prinvesta/controllers/finance_controller.dart';
import 'package:prinvesta/controllers/session_controller.dart';
import 'package:prinvesta/models/app_preferences.dart';
import 'package:prinvesta/models/finance_data.dart';
import 'package:prinvesta/services/app_preferences_service.dart';
import 'package:prinvesta/views/settings/appearance_dialog.dart';
import 'package:prinvesta/views/shell/app_shell.dart';
import 'package:prinvesta/views/shell/mode_switch.dart';
import 'package:prinvesta/views/widgets/motif_surface.dart';
import 'package:prinvesta/views/transactions/transaction_editor.dart';
import 'package:prinvesta/views/widgets/prinvesta_logo.dart';
import 'package:prinvesta/views/widgets/responsive_editor_dialog.dart';
import 'package:prinvesta/views/widgets/record_editor.dart';

import '../helpers/fixtures.dart';

Finder _tooltipStartingWith(String text) => find.byWidgetPredicate(
  (widget) =>
      widget is Tooltip && (widget.message ?? '').split('\n').first == text,
);

class _MemoryPreferences extends AppPreferencesService {
  _MemoryPreferences(this.value);
  AppPreferences value;

  @override
  Future<AppPreferences> load() async => value;

  @override
  Future<void> save(AppPreferences preferences) async => value = preferences;
}

class _Session extends SessionController {
  @override
  Future<SessionState> build() async => const SessionState(profiles: []);
}

class _Finance extends FinanceController {
  @override
  Future<FinanceData?> build() async => fixture();
}

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(1280, 720),
  TargetPlatform platform = TargetPlatform.windows,
  AppPreferences preferences = const AppPreferences(),
  double scale = 1,
}) async {
  debugDefaultTargetPlatformOverride = platform;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final router = GoRouter(
    routes: [
      ShellRoute(
        builder: (_, _, child) => AppShell(child: child),
        routes: [
          for (final path in [
            '/',
            '/settings',
            '/transactions',
            '/planning',
            '/accounts',
            '/more',
          ])
            GoRoute(
              path: path,
              builder: (context, _) => Center(
                child: Wrap(
                  children: [
                    TextButton(
                      onPressed: () => showTransactionEditor(context),
                      child: const Text('Ouvrir le formulaire'),
                    ),
                    TextButton(
                      onPressed: () => showAppearanceDialog(context),
                      child: const Text('Ouvrir l’apparence'),
                    ),
                    TextButton(
                      onPressed: () => showRecordEditor(
                        context,
                        title: 'Échéance',
                        fields: const [
                          EditorField('name', 'Nom'),
                          EditorField('date', 'Date', kind: FieldKind.date),
                        ],
                        onSave: (_) async {},
                      ),
                      child: const Text('Ouvrir une échéance'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appPreferencesServiceProvider.overrideWithValue(
          _MemoryPreferences(preferences),
        ),
        sessionControllerProvider.overrideWith(_Session.new),
        financeControllerProvider.overrideWith(_Finance.new),
      ],
      child: Consumer(
        builder: (context, ref, _) {
          final prefs = ref.watch(appPreferencesProvider).value ?? preferences;
          return MaterialApp.router(
            theme: buildTheme(
              motif: prefs.motif,
              motifIntensity: prefs.motifIntensity,
              preset: prefs.themePreset,
              customPrimary: prefs.customPrimary,
              customAccent: prefs.customAccent,
              customBackground: prefs.customBackground,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            routerConfig: router,
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  testWidgets('tous les motifs de fond sont rendus sans erreur', (
    tester,
  ) async {
    for (final motif in AppMotif.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(motif: motif),
          home: const Scaffold(body: MotifSurface(child: SizedBox.expand())),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: motif.name);
    }
  });
  testWidgets('rétablir l’apparence ne touche pas aux finances', (
    tester,
  ) async {
    await _pump(
      tester,
      preferences: const AppPreferences(
        themePreset: AppThemePreset.custom,
        motif: AppMotif.hearts,
        simpleMode: false,
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AppShell)),
    );
    final before = container
        .read(financeControllerProvider)
        .requireValue!
        .toJson();
    await tester.tap(find.text('Ouvrir l’apparence'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rétablir l’apparence'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'RETABLIR');
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmer définitivement'));
    await tester.pumpAndSettle();
    final preferences = container.read(appPreferencesProvider).requireValue;
    expect(preferences.toJson(), const AppPreferences().toJson());
    expect(
      container.read(financeControllerProvider).requireValue!.toJson(),
      before,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('le switch Simple Avancé est accessible en haut sur mobile', (
    tester,
  ) async {
    await _pump(
      tester,
      size: const Size(320, 568),
      platform: TargetPlatform.android,
    );
    final context = tester.element(find.byType(ModeSwitch));
    final container = ProviderScope.containerOf(context);
    final toggle = find.descendant(
      of: find.byType(ModeSwitch),
      matching: find.byType(Switch),
    );
    expect(
      container.read(appPreferencesProvider).requireValue.simpleMode,
      isTrue,
    );
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(
      container.read(appPreferencesProvider).requireValue.simpleMode,
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });
  for (final platform in [TargetPlatform.windows, TargetPlatform.macOS]) {
    for (final width in [600.0, 640.0, 800.0, 1024.0, 1280.0]) {
      testWidgets('sidebar visible sur ${platform.name} à $width px', (
        tester,
      ) async {
        await _pump(tester, size: Size(width, 720), platform: platform);
        expect(find.byType(PrinvestaMark), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.byTooltip('Disposition du menu'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('la sidebar se replie et se déplie sur Windows', (tester) async {
    await _pump(tester);
    expect(find.text('Mes finances, en confiance.'), findsOneWidget);
    await tester.tap(find.byTooltip('Replier le menu'));
    await tester.pumpAndSettle();
    expect(find.text('Mes finances, en confiance.'), findsNothing);
    expect(_tooltipStartingWith('Comptes'), findsOneWidget);
    await tester.tap(find.byTooltip('Déplier le menu'));
    await tester.pumpAndSettle();
    expect(find.text('Mes finances, en confiance.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('le menu reste accessible dans une petite fenêtre Windows', (
    tester,
  ) async {
    await _pump(tester, size: const Size(480, 640));
    final scaffold = tester.state<ScaffoldState>(find.byType(Scaffold).first);
    scaffold.openDrawer();
    await tester.pumpAndSettle();
    expect(find.text('Comptes'), findsOneWidget);
    await tester.tap(find.text('Comptes'));
    await tester.pumpAndSettle();
    expect(scaffold.isDrawerOpen, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('on peut retrouver la sidebar depuis la barre du haut', (
    tester,
  ) async {
    await _pump(
      tester,
      preferences: const AppPreferences(
        navigationLayout: NavigationLayout.topBar,
      ),
    );
    await tester.tap(find.byTooltip('Disposition du menu'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(
        CheckedPopupMenuItem<NavigationLayout>,
        'Sidebar compacte',
      ),
    );
    await tester.pumpAndSettle();
    expect(_tooltipStartingWith('Comptes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final scenario in [
    (size: Size(1280, 720), scale: 1.0),
    (size: Size(800, 600), scale: 1.0),
    (size: Size(640, 480), scale: 1.0),
    (size: Size(390, 700), scale: 1.0),
    (size: Size(320, 568), scale: 1.0),
    (size: Size(1280, 720), scale: 1.5),
    (size: Size(800, 600), scale: 2.0),
  ]) {
    testWidgets(
      'formulaire lisible à ${scenario.size}, texte ${scenario.scale}',
      (tester) async {
        await _pump(tester, size: scenario.size, scale: scenario.scale);
        await tester.tap(find.text('Ouvrir le formulaire'));
        await tester.pumpAndSettle();
        expect(find.byType(ResponsiveEditorDialog), findsOneWidget);
        expect(find.text('Enregistrer').hitTestable(), findsOneWidget);
        expect(find.text('Annuler').hitTestable(), findsOneWidget);
        if (scenario.size.width >= 1000) {
          expect(tester.getSize(find.byType(Dialog)).width, greaterThan(800));
        }
        await tester.tap(find.text('Annuler'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('palette personnalisée et aperçu du logo sur petit écran', (
    tester,
  ) async {
    await _pump(
      tester,
      size: const Size(320, 568),
      preferences: const AppPreferences(themePreset: AppThemePreset.custom),
    );
    await tester.tap(find.text('Ouvrir l’apparence'));
    await tester.pumpAndSettle();
    expect(find.text('Vos couleurs et votre logo'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Fermer').first);
    await tester.pumpAndSettle();
  });

  testWidgets('formulaire utilisable avec le clavier ouvert', (tester) async {
    await _pump(
      tester,
      size: const Size(390, 700),
      platform: TargetPlatform.android,
    );
    await tester.tap(find.text('Ouvrir le formulaire'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(find.text('Enregistrer').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('éditeur d’échéance adapté aux petits écrans et texte agrandi', (
    tester,
  ) async {
    await _pump(tester, size: const Size(390, 700), scale: 1.5);
    await tester.tap(find.text('Ouvrir une échéance'));
    await tester.pumpAndSettle();
    expect(find.text('Enregistrer').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('le logo suit les couleurs personnalisées via Riverpod', (
    tester,
  ) async {
    await _pump(tester);
    final context = tester.element(find.byType(AppShell));
    final container = ProviderScope.containerOf(context);
    await container
        .read(appPreferencesProvider.notifier)
        .setCustomPalette(primary: 0xFF93482F, accent: 0xFF306B63);
    await tester.pumpAndSettle();
    final mark = find
        .descendant(
          of: find.byType(PrinvestaMark),
          matching: find.byType(Container),
        )
        .first;
    final decoration =
        tester.widget<Container>(mark).decoration! as BoxDecoration;
    expect(
      (decoration.gradient! as LinearGradient).colors.last,
      const Color(0xFF93482F),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'quatre palettes travaillées et la palette personnalisée sont proposées',
    (tester) async {
      await _pump(tester);
      await tester.tap(find.text('Ouvrir l’apparence'));
      await tester.pumpAndSettle();
      for (final preset in curatedThemePresets) {
        expect(find.text(preset.label), findsOneWidget);
      }
      expect(find.text(AppThemePreset.afroSavane.label), findsNothing);
      expect(find.text(AppThemePreset.tech.label), findsNothing);
      await tester.ensureVisible(find.text('Afro · Forêt'));
      await tester.tap(find.text('Afro · Forêt'));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AppearanceDialog)),
      );
      expect(
        container.read(appPreferencesProvider).requireValue.themePreset,
        AppThemePreset.afroForet,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('les motifs sont indépendants de la palette et modifiables', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Ouvrir l’apparence'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Végétal'));
    await tester.tap(find.text('Végétal'));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(AppearanceDialog));
    final container = ProviderScope.containerOf(context);
    expect(
      container.read(appPreferencesProvider).requireValue.motif,
      AppMotif.botanical,
    );
    expect(
      Theme.of(context).extension<AppDecoration>()!.motif,
      AppMotif.botanical,
    );
    await tester.ensureVisible(find.text('Sans motif'));
    await tester.tap(find.text('Sans motif'));
    await tester.pumpAndSettle();
    expect(
      container.read(appPreferencesProvider).requireValue.motif,
      AppMotif.none,
    );
    expect(
      container.read(appPreferencesProvider).requireValue.themePreset,
      AppThemePreset.classic,
    );
    expect(tester.takeException(), isNull);
  });

  for (final scenario in [
    (size: Size(320, 568), scale: 1.0),
    (size: Size(800, 600), scale: 2.0),
  ]) {
    testWidgets(
      'sélecteur de rubrique adapté à ${scenario.size}, texte ${scenario.scale}',
      (tester) async {
        await _pump(tester, size: scenario.size, scale: scenario.scale);
        await tester.tap(find.text('Ouvrir le formulaire'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rubrique'));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
