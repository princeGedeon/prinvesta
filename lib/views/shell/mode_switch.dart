import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../controllers/app_preferences_controller.dart';
import '../widgets/context_help.dart';

class ModeSwitch extends ConsumerWidget {
  const ModeSwitch({this.path = '/', super.key});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(appPreferencesProvider);
    final advanced = !(preferences.value?.simpleMode ?? true);
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            HelpButton(path: path),
            const Spacer(),
            const Text('Simple', style: TextStyle(fontSize: 12)),
            const SizedBox(width: 6),
            Semantics(
              label: 'Mode avancé',
              child: Switch.adaptive(
                value: advanced,
                onChanged: preferences.isLoading
                    ? null
                    : (value) => ref
                          .read(appPreferencesProvider.notifier)
                          .setSimpleMode(!value),
              ),
            ),
            const SizedBox(width: 6),
            const Text('Avancé', style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
