import 'package:material_ui/material_ui.dart';

/// A bounded editor with independently scrolling fields and persistent actions.
class ResponsiveEditorDialog extends StatefulWidget {
  const ResponsiveEditorDialog({
    required this.title,
    required this.child,
    required this.actions,
    this.maxWidth = 900,
    super.key,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final double maxWidth;

  @override
  State<ResponsiveEditorDialog> createState() => _ResponsiveEditorDialogState();
}

class _ResponsiveEditorDialogState extends State<ResponsiveEditorDialog> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final padding = narrow ? 16.0 : 24.0;
    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: narrow ? 0 : 24,
        vertical: narrow ? 0 : 20,
      ),
      constraints: BoxConstraints(maxWidth: widget.maxWidth, maxHeight: 860),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(narrow ? 0 : 16),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: widget.maxWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(padding, 18, padding, 16),
              child: Text(
                widget.title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: Scrollbar(
                controller: _scroll,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: EdgeInsets.all(padding),
                  child: widget.child,
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: EdgeInsets.fromLTRB(padding, 12, padding, 12),
              child: OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: 12,
                overflowSpacing: 8,
                children: widget.actions,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ResponsiveFieldGrid extends StatelessWidget {
  const ResponsiveFieldGrid({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final columns = constraints.maxWidth >= 640 * scale ? 2 : 1;
      final width = (constraints.maxWidth - (columns - 1) * 20) / columns;
      return Wrap(
        spacing: 20,
        runSpacing: 20,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}
