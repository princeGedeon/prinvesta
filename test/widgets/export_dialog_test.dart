import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prinvesta/models/export_options.dart';
import 'package:prinvesta/models/finance_data.dart';
import 'package:prinvesta/views/import_export/export_dialog.dart';

import '../helpers/fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  testWidgets('le dialogue d’export choisit période et devise', (tester) async {
    ExportOptions? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () async {
                result = await showExportDialog(
                  context,
                  data: fixture(),
                  month: DateTime(2026, 1),
                  format: 'pdf',
                );
              },
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();

    expect(find.text('Personnaliser l’export PDF'), findsOneWidget);
    expect(find.text('Du 01/01/2026'), findsOneWidget);
    expect(find.text('Au 31/01/2026'), findsOneWidget);
    expect(find.text('Euro · Euro'), findsOneWidget);

    await tester.tap(find.text('Mois sélectionné'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tout le journal / tous les mois').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exporter le rapport'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.currency, Currency.eur);
    expect(result!.from, isNull);
    expect(result!.to, isNull);
    expect(result!.includeJournal, isTrue);
    expect(result!.includeLogo, isTrue);
  });

  testWidgets('annuler l’export ne produit aucune option', (tester) async {
    ExportOptions? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () async {
                result = await showExportDialog(
                  context,
                  data: fixture(),
                  month: DateTime(2026, 1),
                  format: 'csv',
                );
              },
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('Inclure le journal détaillé'), findsNothing);
    expect(find.text('Inclure mon logo'), findsNothing);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(result, isNull);
  });
}
