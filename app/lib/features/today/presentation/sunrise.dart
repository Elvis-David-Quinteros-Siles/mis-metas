import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/theme.dart';

/// El sol sube detrás de las montañas a medida que se cumplen las metas.
class Sunrise extends StatelessWidget {
  const Sunrise({required this.progress, required this.child, super.key});

  static const _time = Duration(milliseconds: 800);

  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<SunriseColors>()!;
    return TweenAnimationBuilder(
      tween: Tween<double>(end: progress),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : _time,
      curve: Curves.easeOut,
      builder: (context, value, child) =>
          CustomPaint(painter: SunrisePainter(value, colors), child: child),
      child: child,
    );
  }
}

class SunrisePainter extends CustomPainter {
  const SunrisePainter(this.progress, this.colors);

  final double progress;
  final SunriseColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = size;
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = colors.sky)
      ..drawCircle(
        Offset(width * 0.68, height * (0.86 - 0.42 * progress)),
        30,
        Paint()..color = colors.sun,
      )
      ..drawPath(
        _mountain(size, [(0, 0.78), (0.25, 0.6), (0.5, 0.76), (0.8, 0.62)]),
        Paint()..color = colors.farMountain,
      )
      ..drawPath(
        _mountain(size, [(0, 0.86), (0.35, 0.8), (0.62, 0.9), (0.9, 0.78)]),
        Paint()..color = colors.nearMountain,
      );
  }

  static Path _mountain(Size size, List<(double, double)> points) {
    final path = Path()..moveTo(0, size.height);
    for (final (x, y) in points) {
      path.lineTo(size.width * x, size.height * y);
    }
    return path
      ..lineTo(size.width, size.height * (points.last.$2 + 0.06))
      ..lineTo(size.width, size.height)
      ..close();
  }

  @override
  bool shouldRepaint(SunrisePainter old) =>
      old.progress != progress || !identical(old.colors, colors);
}
