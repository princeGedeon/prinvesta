import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';

/// Marque Prinvesta : un « P » stylisé qui se prolonge en courbe de croissance.
class PrinvestaMark extends StatelessWidget {
  const PrinvestaMark({
    this.size = 40,
    this.glow = false,
    this.animate = true,
    super.key,
  });
  final double size;
  final bool glow;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final dark = Color.alphaBlend(
      Colors.black.withValues(alpha: .42),
      palette.primary,
    );
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final foreground = Theme.of(context).colorScheme.onPrimary;
    final accent = Color.lerp(palette.secondary, Colors.white, .18)!;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [dark, palette.primary],
        ),
        borderRadius: BorderRadius.circular(size * .30),
        border: Border.all(
          color: Colors.white.withValues(alpha: .13),
          width: size * .018,
        ),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: palette.primary.withValues(alpha: .24),
                  blurRadius: size * .48,
                  offset: Offset(0, size * .16),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * .28),
        child: animate && !disableAnimations
            ? TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 950),
                curve: Curves.easeOutCubic,
                builder: (context, progress, _) => CustomPaint(
                  painter: _MarkPainter(
                    foreground: foreground,
                    accent: accent,
                    progress: progress,
                  ),
                ),
              )
            : CustomPaint(
                painter: _MarkPainter(
                  foreground: foreground,
                  accent: accent,
                  progress: 1,
                ),
              ),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({
    required this.foreground,
    required this.accent,
    required this.progress,
  });
  final Color foreground;
  final Color accent;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final sheen = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          Colors.white.withValues(alpha: .16),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(-w, 0, w * 3, h));
    final x = (progress * 2.4 - 1.2) * w;
    final band = Path()
      ..moveTo(x - w * .35, 0)
      ..lineTo(x + w * .10, 0)
      ..lineTo(x + w * .50, h)
      ..lineTo(x + w * .05, h)
      ..close();
    canvas.drawPath(band, sheen);

    final white = Paint()
      ..color = foreground
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .09
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final growth = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .066
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final letter = Path()
      ..moveTo(w * .28, h * .78)
      ..lineTo(w * .28, h * .22)
      ..lineTo(w * .51, h * .22)
      ..cubicTo(w * .65, h * .22, w * .73, h * .29, w * .73, h * .38)
      ..cubicTo(w * .73, h * .48, w * .65, h * .55, w * .51, h * .55)
      ..lineTo(w * .28, h * .55);
    canvas.drawPath(letter, white);

    final chart = Path()
      ..moveTo(w * .47, h * .60)
      ..lineTo(w * .59, h * .48)
      ..lineTo(w * .67, h * .54)
      ..lineTo(w * .82, h * .34);
    canvas.drawPath(chart, growth);
    canvas.drawPath(
      Path()
        ..moveTo(w * .73, h * .34)
        ..lineTo(w * .82, h * .34)
        ..lineTo(w * .82, h * .44),
      growth,
    );
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) =>
      foreground != oldDelegate.foreground ||
      accent != oldDelegate.accent ||
      progress != oldDelegate.progress;
}

class PrinvestaLogo extends StatelessWidget {
  const PrinvestaLogo({
    this.markSize = 32,
    this.textSize = 20,
    this.light = false,
    this.showTagline = false,
    this.animate = true,
    super.key,
  });
  final double markSize, textSize;
  final bool light, showTagline, animate;

  @override
  Widget build(BuildContext context) {
    final ink = light ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final accent = light
        ? Color.lerp(context.appColors.primary, Colors.white, .6)!
        : context.appColors.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PrinvestaMark(size: markSize, glow: !light, animate: animate),
        SizedBox(width: markSize * .28),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                maxLines: 1,
                overflow: TextOverflow.clip,
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: 'Prin',
                      style: TextStyle(
                        fontSize: textSize,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.7,
                        color: ink,
                      ),
                    ),
                    TextSpan(
                      text: 'vesta',
                      style: TextStyle(
                        fontSize: textSize,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.7,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
              if (showTagline)
                Text(
                  'Mes finances, en confiance.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: light
                        ? Colors.white.withValues(alpha: .75)
                        : context.appColors.muted,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
