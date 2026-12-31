import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../models/export_options.dart';
import '../../models/finance_data.dart';
import '../widgets/responsive_editor_dialog.dart';

Future<ExportOptions?> showExportDialog(
  BuildContext context, {
  required FinanceData data,
  required DateTime month,
  required String format,
}) => showDialog<ExportOptions>(
  context: context,
  builder: (_) => _ExportDialog(data: data, month: month, format: format),
);

class _ExportDialog extends StatefulWidget {
  const _ExportDialog({
    required this.data,
    required this.month,
    required this.format,
  });
  final FinanceData data;
  final DateTime month;
  final String format;
  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  late Currency _currency = widget.data.settings.defaultCurrency;
  late DateTime _from = DateTime(widget.month.year, widget.month.month);
  late DateTime _to = DateTime(widget.month.year, widget.month.month + 1, 0);
  String _period = 'month';
  bool _journal = true, _logo = true;

  Future<void> _date(bool start) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: start ? _from : _to,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (picked != null) {
      setState(() {
        if (start) {
          _from = picked;
        } else {
          _to = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => ResponsiveEditorDialog(
    maxWidth: 700,
    title: 'Personnaliser l’export ${widget.format.toUpperCase()}',
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: _period == 'custom' && _from.isAfter(_to)
            ? null
            : () => Navigator.pop(
                context,
                ExportOptions(
                  currency: _currency,
                  from: _period == 'all' ? null : _from,
                  to: _period == 'all' ? null : _to,
                  includeJournal: _journal,
                  includeLogo: _logo,
                ),
              ),
        child: const Text('Exporter le rapport'),
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _period,
          decoration: const InputDecoration(labelText: 'Période'),
          items: const [
            DropdownMenuItem(value: 'month', child: Text('Mois sélectionné')),
            DropdownMenuItem(
              value: 'all',
              child: Text('Tout le journal / tous les mois'),
            ),
            DropdownMenuItem(
              value: 'custom',
              child: Text('Période personnalisée'),
            ),
          ],
          onChanged: (value) => setState(() {
            _period = value!;
            if (value == 'month') {
              _from = DateTime(widget.month.year, widget.month.month);
              _to = DateTime(widget.month.year, widget.month.month + 1, 0);
            }
          }),
        ),
        if (_period != 'all')
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: _period == 'custom' ? () => _date(true) : null,
                child: Text('Du ${shortDate(_from)}'),
              ),
              OutlinedButton(
                onPressed: _period == 'custom' ? () => _date(false) : null,
                child: Text('Au ${shortDate(_to)}'),
              ),
            ],
          ),
        if (_period == 'custom' && _from.isAfter(_to))
          const Text('La date de fin doit suivre la date de début.'),
        DropdownButtonFormField<Currency>(
          initialValue: _currency,
          decoration: const InputDecoration(labelText: 'Devise du rapport'),
          items: [
            for (final currency in Currency.values)
              DropdownMenuItem(
                value: currency,
                child: Text(currency.description),
              ),
          ],
          onChanged: (currency) => setState(() => _currency = currency!),
        ),
        const Text(
          'Les montants originaux du journal sont conservés. Les totaux sont convertis dans la devise choisie avec les taux enregistrés, pas des taux historiques. Les centimes EUR/USD sont exportés en unités lisibles (12,50 et non 1250).',
        ),
        if (widget.format != 'csv')
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Inclure le journal détaillé'),
            value: _journal,
            onChanged: (value) => setState(() => _journal = value),
          ),
        if (widget.format == 'pdf')
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Inclure mon logo'),
            value: _logo,
            onChanged: (value) => setState(() => _logo = value),
          ),
        const Text(
          'Rapport non chiffré. Il ne contient pas les fichiers joints ni un instantané caché du profil. Pour restaurer le profil et ses pièces, utilisez la sauvegarde chiffrée .prinvesta.',
        ),
      ],
    ),
  );
}
