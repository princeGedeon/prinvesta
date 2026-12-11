import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../controllers/finance_controller.dart';
import '../../controllers/reminder_controller.dart';
import '../../core/formatters.dart';
import '../../services/finance_service.dart';
import '../transactions/transaction_editor.dart';
import '../widgets/page_widgets.dart';

class RemindersView extends StatelessWidget {
  const RemindersView({super.key});
  @override
  Widget build(BuildContext context) => FinanceBody(
    builder: (context, ref, data, month) {
      final reminders = ref.watch(remindersProvider);
      final warning = ref.watch(notificationWarningProvider);
      return PageContent(
        children: [
          PageHeading(
            'Rappels et échéances',
            'Les prochaines échéances réelles, indépendamment du mois affiché dans les rapports.',
            action: OutlinedButton(
              onPressed: () => context.go('/settings'),
              child: const Text('Configurer les rappels'),
            ),
          ),
          InfoBanner(
            data.settings.notificationsEnabled
                ? 'Les notifications ne contiennent ni montant ni nom de bénéficiaire. Les restrictions du système peuvent retarder leur réception.'
                : 'Les notifications système sont désactivées. Tous vos rappels restent accessibles ici.',
          ),
          if (warning != null) InfoBanner(warning, warning: true),
          for (final r
              in reminders
                  .where(
                    (r) =>
                        !r.id.startsWith('daily-') ||
                        sameMonth(r.dueDate, DateTime.now()),
                  )
                  .take(60))
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Icon(
                          r.dueDate.isBefore(DateTime.now())
                              ? Icons.pending_actions
                              : Icons.event_outlined,
                          color: context.appColors.primary,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(r.detail),
                            Text(
                              'Échéance : ${shortDate(r.dueDate)}',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (r.amount != null)
                        Text(
                          moneyBase(data, r.amount!),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                  if (data.settings.snoozedUntil[r.id] != null &&
                      DateTime.parse(data.settings.snoozedUntil[r.id]!)
                          .isAfter(DateTime.now()))
                    Text(
                      'Rappel reporté au ${shortDate(DateTime.parse(data.settings.snoozedUntil[r.id]!))}',
                      style: const TextStyle(color: AppColors.amber),
                    ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      TextButton(
                        onPressed: () => context.go(r.route),
                        child: const Text('Voir la fiche'),
                      ),
                      if (r.categoryId != null)
                        TextButton(
                          onPressed: () => showTransactionEditor(
                            context,
                            categoryId: r.categoryId,
                            commitmentId: r.commitmentId,
                          ),
                          child: const Text('Noter un versement'),
                        ),
                      TextButton.icon(
                        onPressed: () => perform(
                          context,
                          () => ref.read(reminderControllerProvider).snooze(r),
                          success: 'Rappel reporté de 24 heures.',
                        ),
                        icon: const Icon(Icons.snooze, size: 18),
                        label: const Text('Reporter de 24 h'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
