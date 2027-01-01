import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_theme.dart';
import '../../controllers/finance_controller.dart';
import '../../models/finance_data.dart';
import 'motif_surface.dart';

class FinanceBody extends ConsumerWidget {
  const FinanceBody({required this.builder, super.key});
  final Widget Function(BuildContext, WidgetRef, FinanceData, DateTime) builder;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(financeControllerProvider)
      .when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 40,
                  color: context.appColors.danger,
                ),
                const SizedBox(height: 12),
                const Text('Impossible de charger votre espace.'),
                SelectableText(e.toString()),
                TextButton(
                  onPressed: () => ref.invalidate(financeControllerProvider),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
        data: (data) => data == null
            ? const SizedBox.shrink()
            : builder(context, ref, data, ref.watch(selectedMonthProvider)),
      );
}

class PageContent extends StatelessWidget {
  const PageContent({required this.children, super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => MotifSurface(
    child: SingleChildScrollView(
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 760 ? 16 : 28),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1450),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 22,
            children: children,
          ),
        ),
      ),
    ),
  );
}

class PageHeading extends StatelessWidget {
  const PageHeading(this.title, this.subtitle, {this.action, super.key});
  final String title, subtitle;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 16,
    runSpacing: 12,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: Text(
              subtitle,
              style: TextStyle(color: context.appColors.muted),
            ),
          ),
        ],
      ),
      ?action,
    ],
  );
}

class Surface extends StatelessWidget {
  const Surface({
    required this.child,
    this.padding = const EdgeInsets.all(22),
    super.key,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: padding, child: child),
  );
}

/// Bloc de réglage coloré, avec un léger effet de relief au survol.
class SectionCard extends StatefulWidget {
  const SectionCard({
    required this.title,
    required this.icon,
    required this.accent,
    required this.child,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.all(20),
    super.key,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Color accent;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  State<SectionCard> createState() => _SectionCardState();
}

class _SectionCardState extends State<SectionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark
        ? Color.lerp(widget.accent, Colors.white, .34)!
        : widget.accent;
    final tint = accent.withValues(alpha: dark ? .11 : .07);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: palette.surface,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.alphaBlend(tint, palette.surface), palette.surface],
          ),
          border: Border.all(
            color: Color.alphaBlend(
              accent.withValues(alpha: _hovered ? .45 : .22),
              palette.line,
            ),
            width: _hovered ? 1.4 : 1,
          ),
          boxShadow: [
            if (_hovered)
              BoxShadow(
                color: accent.withValues(alpha: dark ? .20 : .14),
                blurRadius: 22,
                offset: const Offset(0, 9),
              ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: widget.padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(widget.icon, color: accent, size: 21),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (widget.subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              widget.subtitle!,
                              style: TextStyle(
                                fontSize: 12,
                                color: palette.muted,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (widget.trailing != null) ...[
                      const SizedBox(width: 8),
                      widget.trailing!,
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                widget.child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(
    this.title,
    this.description, {
    this.action,
    this.icon = Icons.account_balance_wallet_outlined,
    super.key,
  });
  final String title, description;
  final Widget? action;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Surface(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 30),
      child: Column(
        children: [
          Icon(icon, size: 40, color: context.appColors.primary),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.appColors.muted),
            ),
          ),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    ),
  );
}

class InfoBanner extends StatelessWidget {
  const InfoBanner(this.text, {this.warning = false, super.key});
  final String text;
  final bool warning;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Color.alphaBlend(
        (warning ? context.appColors.warning : context.appColors.secondary)
            .withValues(alpha: .05),
        context.appColors.surface,
      ),
      border: Border.all(color: context.appColors.line),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          warning ? Icons.warning_amber : Icons.info_outline,
          size: 20,
          color: warning
              ? context.appColors.warning
              : context.appColors.primary,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: TextStyle(color: context.appColors.ink)),
        ),
      ],
    ),
  );
}

Future<void> perform(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  try {
    await action();
    if (context.mounted && success != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(success)));
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('FormatException: ', '')),
          backgroundColor: context.appColors.danger,
        ),
      );
    }
  }
}

Future<bool> confirm(BuildContext context, String title, String body) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    ) ??
    false;

class Metric extends StatelessWidget {
  const Metric(this.label, this.value, {this.detail, this.color, super.key});
  final String label, value;
  final String? detail;
  final Color? color;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 230,
    child: Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: context.appColors.muted)),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w700,
                color: color ?? Theme.of(context).colorScheme.onSurface,
                letterSpacing: -.7,
              ),
            ),
          ),
          if (detail != null) ...[
            const SizedBox(height: 6),
            Text(
              detail!,
              style: TextStyle(fontSize: 12, color: context.appColors.muted),
            ),
          ],
        ],
      ),
    ),
  );
}
