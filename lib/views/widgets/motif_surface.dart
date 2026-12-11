import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../models/app_preferences.dart';

/// Decorative only: no hit targets or semantic noise over financial content.
class MotifSurface extends StatelessWidget {
  const MotifSurface({
    required this.child,
    this.motif,
    this.intensity,
    this.color,
    super.key,
  });

  final Widget child;
  final AppMotif? motif;
  final double? intensity;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final decoration =
        Theme.of(context).extension<AppDecoration>() ?? const AppDecoration();
    final selected = motif ?? decoration.motif;
    final strength = (intensity ?? decoration.intensity).clamp(0.0, 1.0);
    if (selected == AppMotif.none || strength == 0) return child;
    return ClipRect(
      child: CustomPaint(
        painter: MotifPainter(
          motif: selected,
          color: (color ?? context.appColors.secondary).withValues(
            alpha: strength * .18,
          ),
        ),
        child: child,
      ),
    );
  }
}

class MotifPainter extends CustomPainter {
  const MotifPainter({required this.motif, required this.color});
  final AppMotif motif;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (motif == AppMotif.none) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    const step = 76.0;
    for (var y = -step; y < size.height + step; y += step) {
      for (var x = -step; x < size.width + step; x += step) {
        canvas.save();
        canvas.translate(x, y);
        switch (motif) {
          case AppMotif.none:
            break;
          case AppMotif.woven:
            canvas.drawPath(
              Path()
                ..moveTo(8, 38)
                ..lineTo(30, 16)
                ..lineTo(52, 38)
                ..lineTo(30, 60)
                ..close(),
              paint,
            );
            canvas.drawLine(const Offset(21, 38), const Offset(39, 38), paint);
            canvas.drawLine(const Offset(60, 8), const Offset(60, 68), paint);
            canvas.drawLine(const Offset(65, 8), const Offset(65, 68), paint);
          case AppMotif.botanical:
            canvas.drawPath(
              Path()
                ..moveTo(24, 68)
                ..quadraticBezierTo(35, 43, 47, 14)
                ..moveTo(34, 44)
                ..cubicTo(11, 43, 13, 22, 34, 44)
                ..moveTo(40, 30)
                ..cubicTo(64, 31, 63, 10, 40, 30)
                ..moveTo(28, 56)
                ..cubicTo(50, 59, 54, 36, 28, 56),
              paint,
            );
          case AppMotif.geometric:
            canvas.drawCircle(const Offset(38, 38), 24, paint);
            canvas.drawLine(const Offset(14, 62), const Offset(62, 14), paint);
            canvas.drawPath(
              Path()
                ..moveTo(10, 10)
                ..lineTo(24, 10)
                ..lineTo(10, 24)
                ..close(),
              paint,
            );
          case AppMotif.hearts:
            canvas.drawPath(
              Path()
                ..moveTo(38, 60)
                ..cubicTo(3, 39, 19, 12, 38, 29)
                ..cubicTo(57, 12, 73, 39, 38, 60)
                ..close(),
              paint,
            );
          case AppMotif.squares:
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(15, 15, 46, 46),
                const Radius.circular(5),
              ),
              paint,
            );
          case AppMotif.rectangles:
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(8, 22, 60, 32),
                const Radius.circular(4),
              ),
              paint,
            );
        }
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant MotifPainter oldDelegate) =>
      motif != oldDelegate.motif || color != oldDelegate.color;
}
