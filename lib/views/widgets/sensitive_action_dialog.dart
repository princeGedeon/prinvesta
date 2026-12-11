import 'package:material_ui/material_ui.dart';

import 'responsive_editor_dialog.dart';

/// Two separate steps; no mutation is performed by this confirmation helper.
Future<bool> confirmSensitiveAction(
  BuildContext context,
  String title,
  String consequences, {
  String phrase = 'SUPPRIMER',
}) async {
  final first = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => ResponsiveEditorDialog(
      maxWidth: 620,
      title: title,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        OutlinedButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Continuer'),
        ),
      ],
      child: Text('Étape 1 sur 2\n\n$consequences'),
    ),
  );
  if (first != true || !context.mounted) return false;
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _FinalConfirmation(
          title: title,
          consequences: consequences,
          phrase: phrase,
        ),
      ) ??
      false;
}

class _FinalConfirmation extends StatefulWidget {
  const _FinalConfirmation({
    required this.title,
    required this.consequences,
    required this.phrase,
  });
  final String title, consequences, phrase;

  @override
  State<_FinalConfirmation> createState() => _FinalConfirmationState();
}

class _FinalConfirmationState extends State<_FinalConfirmation> {
  bool _understood = false;
  String _typed = '';

  @override
  Widget build(BuildContext context) => ResponsiveEditorDialog(
    maxWidth: 620,
    title: 'Dernière vérification',
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: _understood && _typed.trim() == widget.phrase
            ? () => Navigator.pop(context, true)
            : null,
        style: FilledButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.error,
          foregroundColor: Theme.of(context).colorScheme.onError,
        ),
        child: const Text('Confirmer définitivement'),
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Étape 2 sur 2'),
        const SizedBox(height: 12),
        Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(widget.consequences),
        const SizedBox(height: 16),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('J’ai compris les conséquences de cette action.'),
          value: _understood,
          onChanged: (value) => setState(() => _understood = value == true),
        ),
        const SizedBox(height: 12),
        TextField(
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: 'Saisissez ${widget.phrase}',
            helperText: 'La saisie seule ne valide pas : utilisez le bouton de confirmation.',
            helperMaxLines: 3,
          ),
          onChanged: (value) => setState(() => _typed = value),
        ),
      ],
    ),
  );
}
