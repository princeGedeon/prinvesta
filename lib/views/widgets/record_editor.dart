import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../models/enums.dart';
import 'page_widgets.dart';

enum FieldKind {
  text,
  password,
  money,
  decimal,
  integer,
  date,
  multiline,
  toggle,
  choice,
}

class EditorField {
  const EditorField(
    this.key,
    this.label, {
    this.kind = FieldKind.text,
    this.initial,
    this.required = true,
    this.choices = const {},
    this.help,
    this.currency = Currency.xof,
  });
  final String key, label;
  final FieldKind kind;
  final Object? initial;
  final bool required;
  final Map<String, String> choices;
  final String? help;
  final Currency currency;
}

Future<void> showRecordEditor(
  BuildContext context, {
  required String title,
  required List<EditorField> fields,
  required Future<void> Function(Map<String, dynamic>) onSave,
  String? description,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _RecordEditor(
    title: title,
    fields: fields,
    onSave: onSave,
    description: description,
  ),
);

class _RecordEditor extends StatefulWidget {
  const _RecordEditor({
    required this.title,
    required this.fields,
    required this.onSave,
    this.description,
  });
  final String title;
  final String? description;
  final List<EditorField> fields;
  final Future<void> Function(Map<String, dynamic>) onSave;
  @override
  State<_RecordEditor> createState() => _RecordEditorState();
}

class _RecordEditorState extends State<_RecordEditor> {
  final _form = GlobalKey<FormState>();
  final _values = <String, dynamic>{};
  final _controllers = <String, TextEditingController>{};
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    for (final f in widget.fields) {
      final initial = f.initial;
      _values[f.key] = initial is DateTime
          ? DateTime(initial.year, initial.month, initial.day)
          : initial;
      if (![
        FieldKind.toggle,
        FieldKind.choice,
        FieldKind.date,
      ].contains(f.kind)) {
        _controllers[f.key] = TextEditingController(
          text: f.kind == FieldKind.money && f.initial is num
              ? moneyInput((f.initial! as num).round(), currency: f.currency)
              : f.initial?.toString() ?? '',
        );
      }
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(_values);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString().replaceFirst('FormatException: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 530,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                if (widget.description != null) Text(widget.description!),
                ...widget.fields.map(_field),
                if (_error != null) InfoBanner(_error!, warning: true),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Enregistrement…' : 'Enregistrer'),
        ),
      ],
    ),
  );
  Widget _field(EditorField f) {
    if (f.kind == FieldKind.toggle) {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(f.label),
        subtitle: f.help == null ? null : Text(f.help!),
        value: _values[f.key] as bool? ?? false,
        onChanged: _busy ? null : (v) => setState(() => _values[f.key] = v),
      );
    }
    if (f.kind == FieldKind.choice) {
      return DropdownButtonFormField<String>(
        initialValue: _values[f.key] as String?,
        isExpanded: true,
        decoration: InputDecoration(labelText: f.label, helperText: f.help),
        items: f.choices.entries
            .map(
              (e) => DropdownMenuItem(
                value: e.key,
                child: Text(e.value, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
        onChanged: _busy ? null : (v) => _values[f.key] = v,
        validator: (v) =>
            f.required && v == null ? 'Choisissez une valeur.' : null,
      );
    }
    if (f.kind == FieldKind.date) {
      return FormField<DateTime>(
        initialValue: _values[f.key] as DateTime?,
        validator: (v) =>
            f.required && v == null ? 'Choisissez une date.' : null,
        builder: (state) => InkWell(
          onTap: _busy
              ? null
              : () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: state.value ?? DateTime.now(),
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (date != null) {
                    state.didChange(date);
                    _values[f.key] = date;
                  }
                },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: f.label,
              helperText: f.help,
              errorText: state.errorText,
              suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
            ),
            child: Text(
              state.value == null
                  ? 'Choisir une date'
                  : shortDate(state.value!),
            ),
          ),
        ),
      );
    }
    return TextFormField(
      controller: _controllers[f.key],
      enabled: !_busy,
      obscureText: f.kind == FieldKind.password,
      maxLines: f.kind == FieldKind.multiline ? 3 : 1,
      maxLength: f.kind == FieldKind.multiline ? 2000 : 150,
      decoration: InputDecoration(
        labelText: f.label,
        helperText: f.help,
        counterText: '',
        suffixText: f.kind == FieldKind.money ? f.currency.symbol : null,
      ),
      keyboardType:
          [
            FieldKind.money,
            FieldKind.decimal,
            FieldKind.integer,
          ].contains(f.kind)
          ? const TextInputType.numberWithOptions(signed: true, decimal: true)
          : TextInputType.text,
      validator: (v) {
        if (v == null || v.trim().isEmpty) {
          return f.required ? 'Ce champ est obligatoire.' : null;
        }
        if ([FieldKind.money, FieldKind.integer].contains(f.kind)) {
          try {
            parseMoney(
              v,
              currency: f.kind == FieldKind.money ? f.currency : Currency.xof,
            );
          } catch (_) {
            return f.kind == FieldKind.money
                ? 'Indiquez un montant valide en ${f.currency.label}.'
                : 'Indiquez un nombre entier.';
          }
        }
        if (f.kind == FieldKind.decimal) {
          final n = double.tryParse(v.replaceAll(',', '.'));
          if (n == null || !n.isFinite) return 'Indiquez un nombre valide.';
        }
        return null;
      },
      onSaved: (v) {
        if ([FieldKind.money, FieldKind.integer].contains(f.kind)) {
          _values[f.key] = (v ?? '').trim().isEmpty
              ? 0
              : parseMoney(
                  v!,
                  currency: f.kind == FieldKind.money
                      ? f.currency
                      : Currency.xof,
                );
        } else if (f.kind == FieldKind.decimal) {
          _values[f.key] = double.parse((v ?? '0').replaceAll(',', '.'));
        } else {
          _values[f.key] = v!.trim();
        }
      },
    );
  }
}
