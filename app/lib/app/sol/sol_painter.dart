import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:mismetas/app/sol/sol_pose.dart';

const _ink = Color(0xFF4A1538);
const _skin = Color(0xFFFFE07A);
const _edge = Color(0xFFE8842B);
const _cream = Color(0xFFFFF1D0);
const _coral = Color(0xFFFF6F61);

/// Un vaivén de 0 a 1 que empieza en 0.
double _wave(double seconds, double period) =>
    (1 - cos(2 * pi * seconds / period)) / 2;

/// Dibuja a Sol con el cuerpo en el centro y de radio [radius].
///
/// [seconds] es el tiempo que lleva moviéndose y [life] cuánto se mueve: con 0
/// queda en su postura de descanso. Sin [hands], en dibujos pequeños.
void paintSol(
  Canvas canvas,
  Offset center,
  double radius, {
  required SolPose pose,
  required double seconds,
  required double life,
  bool hands = true,
}) {
  canvas
    ..save()
    ..translate(center.dx, center.dy)
    ..scale(radius / 50);
  final beat =
      life *
      _wave(seconds, switch (pose.motion) {
        SolMotion.breathe => 3.2,
        SolMotion.bounce => 2,
        SolMotion.jump => 0.9,
      });
  if (pose.motion == SolMotion.jump) {
    canvas
      ..translate(0, -14 * beat)
      ..scale(1.03 - 0.06 * beat, 0.97 + 0.07 * beat);
  } else {
    canvas
      ..translate(0, 2 * beat)
      ..scale(1 + 0.035 * beat, 1 - 0.035 * beat);
  }
  final sway = life * sin(2 * pi * seconds / 4.6);
  if (pose.moon < 1) {
    // Para ser luna, los rayos se esconden detrás del cuerpo.
    canvas
      ..save()
      ..scale(1 - 0.35 * pose.moon);
    _petals(canvas, 14, 10, const Color(0xFFFFB52E), pi / 12 - 0.1 * sway);
    _petals(canvas, 23, 11, const Color(0xFFFF8F3A), 0.12 * sway);
    canvas.restore();
  }
  _body(canvas, pose.moon);
  _face(canvas, pose, seconds, life);
  if (pose.cap > 0) _cap(canvas, pose.cap, life * sin(2 * pi * seconds / 3.6));
  if (pose.prop == SolProp.book) _book(canvas);
  if (hands) {
    _hand(canvas, pose.left, -1, seconds, life);
    _hand(canvas, pose.right, 1, seconds, life, prop: pose.prop);
  }
  canvas.restore();
  if (pose.cap == 1 && life > 0) {
    _snores(canvas, center, radius / 50, seconds, life);
  }
}

Paint _fill(Color color) => Paint()..color = color;

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void _petals(
  Canvas canvas,
  double length,
  double width,
  Color color,
  double angle,
) {
  final petal = Path()
    ..moveTo(-width, -47)
    ..quadraticBezierTo(-width * 0.75, -50 - length * 0.55, 0, -50 - length)
    ..quadraticBezierTo(width * 0.75, -50 - length * 0.55, width, -47)
    ..close();
  final paint = _fill(color);
  canvas
    ..save()
    ..rotate(angle);
  for (var i = 0; i < 12; i++) {
    canvas
      ..drawPath(petal, paint)
      ..rotate(pi / 6);
  }
  canvas.restore();
}

void _body(Canvas canvas, double moon) {
  Paint shade(int sun, int night) =>
      _fill(Color.lerp(Color(sun), Color(night), moon)!);
  final cheek = _fill(const Color(0xBFFF8A73));
  canvas
    ..drawCircle(Offset.zero, 50, shade(0xFFFFB52E, 0xFFF0D79A))
    ..drawCircle(const Offset(-2.5, -3), 46.5, shade(0xFFFFD43B, 0xFFFFF1C9))
    ..drawOval(_oval(-32, 9, 8, 5.5), cheek)
    ..drawOval(_oval(32, 9, 8, 5.5), cheek)
    ..save()
    ..translate(-23, -31)
    ..rotate(-0.66)
    ..drawOval(_oval(0, 0, 11, 6), shade(0xFFFFE98F, 0xFFFFFBEA))
    ..restore();
  if (moon == 0) return;
  final crater = _fill(const Color(0xFFE9CD8C).withValues(alpha: moon));
  canvas
    ..drawCircle(const Offset(-34, 20), 5, crater)
    ..drawCircle(const Offset(34, -20), 4, crater)
    ..drawCircle(const Offset(24, 34), 6, crater);
}

Rect _oval(double x, double y, double rx, double ry) =>
    Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2);

Path _curve(double x, double y, double cx, double cy, double dx, double dy) =>
    Path()
      ..moveTo(x, y)
      ..relativeQuadraticBezierTo(cx, cy, dx, dy);

void _face(Canvas canvas, SolPose pose, double seconds, double life) {
  switch (pose.brows) {
    case SolBrows.none:
      break;
    case SolBrows.raised:
      canvas
        ..drawPath(_curve(-24, -23, 7, -6, 14, -2), _stroke(_ink, 3.4))
        ..drawPath(_curve(10, -25, 7, -4, 14, 2), _stroke(_ink, 3.4));
    case SolBrows.tender:
      canvas
        ..drawPath(_curve(-26, -19, 7, -1, 12, -6), _stroke(_ink, 3.4))
        ..drawPath(_curve(14, -25, 5, 5, 12, 6), _stroke(_ink, 3.4));
  }
  _eyes(canvas, pose, seconds, life);
  switch (pose.mouth) {
    case SolMouth.smile:
      canvas.drawPath(_curve(-9, 12, 9, 9, 18, 0), _stroke(_ink, 4));
    case SolMouth.laugh:
      final mouth = Path()
        ..moveTo(-14, 9)
        ..quadraticBezierTo(0, 13, 14, 9)
        ..quadraticBezierTo(13, 27, 0, 27)
        ..quadraticBezierTo(-13, 27, -14, 9)
        ..close();
      canvas
        ..drawPath(mouth, _fill(const Color(0xFF8A1C3F)))
        ..save()
        ..clipPath(mouth)
        ..drawOval(_oval(0, 26, 9, 6), _fill(const Color(0xFFFF7C8E)))
        ..restore()
        ..drawPath(mouth, _stroke(_ink, 3));
    case SolMouth.snore:
      final size = 1 + life * 0.25 * sin(2 * pi * seconds / 3.6);
      final snore = _oval(0, 17, 5 * size, 6 * size);
      canvas
        ..drawOval(snore, _fill(const Color(0xFF8A1C3F)))
        ..drawOval(snore, _stroke(_ink, 2.6));
  }
}

void _eyes(Canvas canvas, SolPose pose, double seconds, double life) {
  // Parpadea cada 4,5 s.
  final moment = seconds % 4.5 / 4.5;
  final blink = moment > 0.93
      ? 1 - life * 0.92 * sin(pi * (moment - 0.93) / 0.07)
      : 1.0;
  canvas
    ..save()
    ..translate(0, -5)
    ..scale(1, max(0.08, pose.eyelid * (pose.eyes == SolEyes.open ? blink : 1)))
    ..translate(0, 5);
  switch (pose.eyes) {
    case SolEyes.open:
      final wander = pose.wanders
          ? Offset(4 * life * sin(2 * pi * seconds / 7), 0)
          : Offset.zero;
      final look = pose.look + wander;
      canvas.translate(look.dx, look.dy);
      final size = pose.eyeSize;
      for (final x in [-17.0, 17.0]) {
        canvas
          ..drawOval(_oval(x, -5, 6.8 * size, 9 * size), _fill(_ink))
          ..drawCircle(
            Offset(x + 2.3, -9),
            2.9 * size,
            _fill(const Color(0xFFFFFFFF)),
          )
          ..drawCircle(
            Offset(x - 2.2, -1),
            1.4,
            _fill(const Color(0xFFFFFFFF)),
          );
      }
    case SolEyes.joyful:
      canvas
        ..drawPath(_curve(-25, -3, 8, -11, 16, 0), _stroke(_ink, 4.6))
        ..drawPath(_curve(9, -3, 8, -11, 16, 0), _stroke(_ink, 4.6));
    case SolEyes.closed:
      canvas
        ..drawPath(_curve(-25, -5, 8, 8, 16, 0), _stroke(_ink, 4.2))
        ..drawPath(_curve(9, -5, 8, 8, 16, 0), _stroke(_ink, 4.2));
    case SolEyes.sleepy:
      for (final x in [-17.0, 17.0]) {
        canvas
          ..drawArc(_oval(x, -5, 6, 7), 0, pi, true, _fill(_ink))
          ..drawPath(_curve(x - 8, -5, 8, 0, 16, 0), _stroke(_ink, 4.2));
      }
  }
  canvas.restore();
}

/// [side] es -1 para la izquierda y 1 para la derecha.
void _hand(
  Canvas canvas,
  SolHand hand,
  double side,
  double seconds,
  double life, {
  SolProp prop = SolProp.none,
}) {
  // Saluda un rato y descansa otro.
  final moment = seconds % 3.2 / 3.2;
  final waving = hand.waves && moment < 0.55
      ? life * 0.4 * sin(moment / 0.55 * 6 * pi)
      : 0.0;
  final skin = _fill(_skin);
  final edge = _stroke(_edge, 2.2);
  canvas
    ..save()
    ..translate(hand.position.dx, hand.position.dy)
    ..rotate(hand.angle + waving);
  if (prop == SolProp.bell) _bell(canvas);
  if (prop == SolProp.pencil) _pencil(canvas);
  if (hand.closed) {
    canvas
      ..drawCircle(Offset.zero, 11.5, skin)
      ..drawCircle(Offset.zero, 11.5, edge)
      ..restore();
    return;
  }
  canvas
    ..scale(side, 1)
    ..save()
    ..translate(-14, 2)
    ..rotate(-0.66)
    ..drawOval(_oval(0, 0, 4.6, 8), skin)
    ..drawOval(_oval(0, 0, 4.6, 8), edge)
    ..restore();
  for (final (x, y) in [(-8.4, -15.0), (8.4, -15.0), (0.0, -18.0)]) {
    final finger = RRect.fromRectAndRadius(
      Rect.fromLTWH(x - 4.6, y, 9.2, 20),
      const Radius.circular(4.6),
    );
    canvas
      ..drawRRect(finger, skin)
      ..drawRRect(finger, edge);
  }
  final palm = Path()
    ..moveTo(-13, -3)
    ..lineTo(-13, 3)
    ..arcToPoint(
      const Offset(13, 3),
      radius: const Radius.elliptical(13, 11),
      clockwise: false,
    )
    ..lineTo(13, -3);
  canvas
    ..drawPath(palm, skin)
    ..drawPath(palm, edge)
    ..restore();
}

void _bell(Canvas canvas) {
  final bell = Path()
    ..moveTo(-14, -10)
    ..quadraticBezierTo(-12, -36, 0, -36)
    ..quadraticBezierTo(12, -36, 14, -10)
    ..close();
  canvas
    ..drawCircle(const Offset(0, -8), 4.5, _fill(_ink))
    ..drawPath(bell, _fill(_coral))
    ..drawPath(bell, _stroke(_ink, 2.6));
}

void _pencil(Canvas canvas) {
  final wood = Path()
    ..moveTo(-5, -36)
    ..lineTo(5, -36)
    ..lineTo(5, 12)
    ..lineTo(0, 24)
    ..lineTo(-5, 12)
    ..close();
  canvas
    ..save()
    ..rotate(-0.66)
    ..drawPath(wood, _fill(_coral))
    ..drawPath(
      Path()
        ..moveTo(-5, 12)
        ..lineTo(5, 12)
        ..lineTo(0, 24)
        ..close(),
      _fill(_cream),
    )
    ..drawPath(wood, _stroke(_ink, 2.4))
    ..restore();
}

void _book(Canvas canvas) {
  final pages = Path()
    ..moveTo(-34, 32)
    ..quadraticBezierTo(-16, 24, 0, 34)
    ..quadraticBezierTo(16, 24, 34, 32)
    ..lineTo(34, 60)
    ..quadraticBezierTo(16, 52, 0, 62)
    ..quadraticBezierTo(-16, 52, -34, 60)
    ..close();
  final lines = Path()
    ..moveTo(0, 34)
    ..lineTo(0, 62);
  for (final y in [40.0, 48.0]) {
    lines
      ..moveTo(-25, y)
      ..relativeQuadraticBezierTo(9, -3, 17, 1)
      ..moveTo(25, y)
      ..relativeQuadraticBezierTo(-9, -3, -17, 1);
  }
  canvas
    ..drawPath(pages, _fill(const Color(0xFFFFFFFF)))
    ..drawPath(lines, _stroke(const Color(0xFFC8A6C8), 2.6))
    ..drawPath(pages, _stroke(_ink, 3));
}

void _cap(Canvas canvas, double shown, double sway) {
  final cap = Path()
    ..moveTo(-37, -32)
    ..quadraticBezierTo(-22, -78, 24, -80)
    ..quadraticBezierTo(50, -78, 58, -52)
    ..quadraticBezierTo(34, -62, 36, -34)
    ..quadraticBezierTo(0, -48, -37, -32)
    ..close();
  canvas
    ..save()
    // Al despertar, el gorro se encoge y desaparece.
    ..translate(0, -34)
    ..rotate(0.08 * sway)
    ..scale(shown)
    ..translate(0, 34)
    ..drawPath(cap, _fill(const Color(0xFF7B4BC4)))
    ..save()
    ..clipPath(cap)
    ..drawPath(
      Path()
        ..moveTo(-12, -66)
        ..quadraticBezierTo(0, -56, 2, -36)
        ..moveTo(16, -84)
        ..quadraticBezierTo(24, -66, 24, -36),
      _stroke(const Color(0xFFA67BE8), 7)..strokeCap = StrokeCap.butt,
    )
    ..restore()
    ..drawPath(_curve(-39, -29, 39, -18, 78, -2), _stroke(_cream, 11))
    ..drawCircle(const Offset(59, -49), 8, _fill(_cream))
    ..restore();
}

/// Las «Z» que suben mientras duerme.
void _snores(
  Canvas canvas,
  Offset center,
  double scale,
  double seconds,
  double life,
) {
  for (final (delay, size) in [(0.0, 12.0), (1.8, 16.0)]) {
    if (seconds < delay) continue;
    final moment = (seconds - delay) % 3.6 / 3.6;
    final alpha = life * (moment < 0.35 ? moment / 0.35 : (1 - moment) / 0.65);
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(scale)
      ..translate(64 + 14 * moment, -66 - 30 * moment)
      ..drawPath(
        Path()
          ..lineTo(size, 0)
          ..lineTo(0, size)
          ..lineTo(size, size),
        _stroke(_cream.withValues(alpha: alpha), 4.5),
      )
      ..restore();
  }
}
