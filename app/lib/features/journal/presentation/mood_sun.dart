import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/sol/sol_painter.dart';
import 'package:mismetas/app/sol/sol_pose.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';

/// Sol con uno de los cinco ánimos. Ninguno es triste (RF-32.2). El nombre va
/// siempre al lado, así que el dibujo no se lee.
class MoodSun extends StatelessWidget {
  const MoodSun(this.mood, {required this.size, super.key});

  final Mood mood;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _MoodPainter(mood));
}

class _MoodPainter extends CustomPainter {
  const _MoodPainter(this.mood);

  final Mood mood;

  static const _hand = SolHand(Offset.zero, 0);

  static SolPose _pose(Mood mood) {
    final (eyes, mouth) = switch (mood) {
      Mood.radiant => (SolEyes.joyful, SolMouth.laugh),
      Mood.happy || Mood.tough => (SolEyes.open, SolMouth.smile),
      Mood.calm => (SolEyes.closed, SolMouth.smile),
      Mood.tired => (SolEyes.sleepy, SolMouth.smile),
    };
    return SolPose(eyes: eyes, mouth: mouth, left: _hand, right: _hand);
  }

  /// Lo de alrededor está dibujado en un cuadro de 200, con Sol en el centro.
  static const _box = 200.0;

  @override
  void paint(Canvas canvas, Size size) {
    paintSol(
      canvas,
      size.center(Offset.zero),
      size.width * 0.27,
      pose: _pose(mood),
      seconds: 0,
      life: 0,
      hands: false,
    );
    canvas
      ..save()
      ..scale(size.width / _box);
    switch (mood) {
      case Mood.radiant:
        for (final star in [
          _star(const Offset(28, 50), 14),
          _star(const Offset(174, 41), 11),
        ]) {
          canvas
            ..drawPath(star, _fill(const Color(0xFFFFC93A)))
            ..drawPath(star, _line(const Color(0xFFA85F00), 2));
        }
      case Mood.happy:
        break;
      case Mood.calm:
        for (final x in [22.0, 122.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(x, 158)
              ..relativeQuadraticBezierTo(14, -10, 28, 0)
              ..relativeQuadraticBezierTo(14, 10, 28, 0),
            _line(const Color(0xFF4F86D0), 6),
          );
        }
      case Mood.tired:
        canvas.drawPath(
          Path()
            ..addPolygon(const [
              Offset(150, 20),
              Offset(170, 20),
              Offset(150, 42),
              Offset(170, 42),
            ], false)
            ..addPolygon(const [
              Offset(178, 50),
              Offset(190, 50),
              Offset(178, 63),
              Offset(190, 63),
            ], false),
          _line(const Color(0xFF9A6FDB), 6),
        );
      case Mood.tough:
        final cloud = Path()
          ..moveTo(118, 62)
          ..lineTo(172, 62)
          ..arcToPoint(
            const Offset(174, 28),
            radius: const Radius.circular(17),
            clockwise: false,
          )
          ..arcToPoint(
            const Offset(124, 24),
            radius: const Radius.circular(26),
            clockwise: false,
          )
          ..arcToPoint(
            const Offset(118, 62),
            radius: const Radius.circular(19),
            clockwise: false,
          )
          ..close();
        final heart = Path()
          ..moveTo(100, 170)
          ..cubicTo(66, 146, 78, 122, 100, 138)
          ..cubicTo(122, 122, 134, 146, 100, 170)
          ..close();
        canvas
          ..drawPath(cloud, _fill(const Color(0xFFFFFFFF)))
          ..drawPath(cloud, _line(const Color(0xFF75557A), 4))
          ..drawPath(heart, _fill(const Color(0xFFE0406A)))
          ..drawPath(heart, _line(const Color(0xFFFFFFFF), 4));
    }
    canvas.restore();
  }

  static Path _star(Offset center, double size) {
    final path = Path()..moveTo(center.dx, center.dy - size);
    for (final (x, y) in [(1, 0), (0, 1), (-1, 0), (0, -1)]) {
      path.quadraticBezierTo(
        center.dx,
        center.dy,
        center.dx + size * x,
        center.dy + size * y,
      );
    }
    return path..close();
  }

  static Paint _fill(Color color) => Paint()..color = color;

  static Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  bool shouldRepaint(_MoodPainter old) => old.mood != mood;
}
