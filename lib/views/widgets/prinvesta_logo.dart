import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';

/// Marque Prinvesta : un « P » qui se prolonge en courbe de croissance.
class PrinvestaMark extends StatelessWidget {
  const PrinvestaMark({this.size = 44, this.glow = false, super.key});
  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.alphaBlend(
            Colors.black.withValues(alpha: .45),
            context.appColors.primary,
          ),
          context.appColors.primary,
        ],
      ),
      borderRadius: BorderRadius.circular(size * .29),
      boxShadow: glow
          ? [
              BoxShadow(
                color: context.appColors.primary.withValues(alpha: .26),
                blurRadius: size * .5,
                offset: Offset(0, size * .18),
              ),
            ]
          : null,
    ),
    child: CustomPaint(
      painter: _MarkPainter(
        foreground: Theme.of(context).colorScheme.onPrimary,
        accent: context.appColors.secondary,
      ),
    ),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({required this.foreground, required this.accent});
  final Color foreground;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final white = Paint()
      ..color = foreground
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final growth = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .062
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final letter = Path()
      ..moveTo(w * .30, h * .78)
      ..lineTo(w * .30, h * .24)
      ..lineTo(w * .53, h * .24)
      ..cubicTo(w * .67, h * .24, w * .74, h * .30, w * .74, h * .38)
      ..cubicTo(w * .74, h * .47, w * .67, h * .53, w * .53, h * .53)
      ..lineTo(w * .30, h * .53);
    canvas.drawPath(letter, white);

    final chart = Path()
      ..moveTo(w * .50, h * .56)
      ..lineTo(w * .61, h * .46)
      ..lineTo(w * .68, h * .51)
      ..lineTo(w * .81, h * .35);
    canvas.drawPath(chart, growth);
    canvas.drawPath(
      Path()
        ..moveTo(w * .72, h * .35)
        ..lineTo(w * .81, h * .35)
        ..lineTo(w * .81, h * .44),
      growth,
    );
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) =>
      foreground != oldDelegate.foreground || accent != oldDelegate.accent;
}

class PrinvestaLogo extends StatelessWidget {
  const PrinvestaLogo({
    this.markSize = 36,
    this.textSize = 23,
    this.light = false,
    this.showTagline = false,
    super.key,
  });
  final double markSize, textSize;
  final bool light, showTagline;

  @override
  Widget build(BuildContext context) {
    final ink = light ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final accent = light
        ? Color.lerp(context.appColors.primary, Colors.white, .6)!
        : context.appColors.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PrinvestaMark(size: markSize, glow: !light),
        SizedBox(width: markSize * .30),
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
                        letterSpacing: -1,
                        color: ink,
                      ),
                    ),
                    TextSpan(
                      text: 'vesta',
                      style: TextStyle(
                        fontSize: textSize,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1,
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
                    fontSize: 11.5,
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
