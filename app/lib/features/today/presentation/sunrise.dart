import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/theme.dart';

/// El sol sube detrás de las montañas a medida que se cumplen las metas.
class Sunrise extends StatelessWidget {
  const Sunrise({
    required this.progress,
    required this.child,
    this.sceneHeight = compact,
    super.key,
  });

  /// Alto del paisaje en Hoy. El texto va por encima de él (S-25).
  static const compact = 96.0;
  static const _time = Duration(milliseconds: 800);

  final double progress;
  final double sceneHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TweenAnimationBuilder(
      tween: Tween<double>(end: progress),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : _time,
      curve: Curves.easeOut,
      builder: (context, value, child) => CustomPaint(
        painter: SunrisePainter(
          value,
          theme.extension<SunriseColors>()!,
          ground: theme.colorScheme.surface,
          sceneHeight: sceneHeight,
        ),
        child: child,
      ),
      child: child,
    );
  }
}

class SunrisePainter extends CustomPainter {
  const SunrisePainter(
    this.progress,
    this.colors, {
    required this.ground,
    required this.sceneHeight,
  });

  final double progress;
  final SunriseColors colors;

  /// Color de la pantalla: el paisaje termina en él, sin un corte recto.
  final Color ground;
  final double sceneHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    final top = size.height - sceneHeight;
    final sun = Offset(
      size.width * 0.7,
      top + sceneHeight * (0.82 - 0.5 * progress),
    );
    final radius = sceneHeight * 0.22;
    canvas
      ..clipRect(area)
      ..drawRect(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colors.sky, colors.horizon],
          ).createShader(area),
      );
    for (final (scale, alpha) in [(2.0, 0.16), (1.5, 0.28), (1.0, 1.0)]) {
      canvas.drawCircle(
        sun,
        radius * scale,
        Paint()..color = colors.sun.withValues(alpha: alpha),
      );
    }
    for (final (color, ridge) in [
      (
        colors.farMountain,
        const [(0.0, 0.6), (0.3, 0.32), (0.68, 0.66), (1.0, 0.36)],
      ),
      (colors.nearMountain, const [(0.0, 0.58), (0.46, 0.82), (1.0, 0.6)]),
      (ground, const [(0.0, 0.98), (0.4, 0.86), (1.0, 0.98)]),
    ]) {
      canvas.drawPath(_hills(size, top, ridge), Paint()..color = color);
    }
  }

  /// Cerros suaves que pasan por las cimas y los valles de [ridge].
  Path _hills(Size size, double top, List<(double, double)> ridge) {
    Offset at((double, double) point) =>
        Offset(size.width * point.$1, top + sceneHeight * point.$2);
    var from = at(ridge.first);
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(from.dx, from.dy);
    for (final point in ridge.skip(1)) {
      final to = at(point);
      final middle = (from.dx + to.dx) / 2;
      path.cubicTo(middle, from.dy, middle, to.dy, to.dx, to.dy);
      from = to;
    }
    return path
      ..lineTo(size.width, size.height)
      ..close();
  }

  @override
  bool shouldRepaint(SunrisePainter old) =>
      old.progress != progress ||
      old.ground != ground ||
      old.sceneHeight != sceneHeight ||
      !identical(old.colors, colors);
}
