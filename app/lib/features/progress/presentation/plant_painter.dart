import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:mismetas/features/progress/domain/plant.dart';

const _ink = Color(0xFF4A1538);
const _stem = Color(0xFF3F8F4F);
const _leaf = Color(0xFF63B75D);
const _leafLight = Color(0xFF93D47A);

Paint _fill(Color c) => Paint()..color = c;
Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// La planta en su maceta (S-93). Solo cambia de etapa: nunca está triste.
class PlantPainter extends CustomPainter {
  const PlantPainter(this.stage, {required this.scale, this.base});

  /// Alto y ancho de la etapa más grande, sin escala.
  static const tallest = 260.0;
  static const widest = 212.0;

  final PlantStage stage;
  final double scale;

  /// Donde apoya la maceta. Sin él, abajo en el centro.
  final Offset? base;

  @override
  void paint(Canvas canvas, Size size) {
    final foot = base ?? Offset(size.width / 2, size.height - 7 * scale);
    canvas
      ..save()
      ..translate(foot.dx, foot.dy)
      ..scale(scale);
    _paintPlant(canvas, stage);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PlantPainter old) =>
      old.stage != stage || old.scale != scale || old.base != base;
}

/// La maceta apoya en (0, 0).
void _paintPlant(Canvas canvas, PlantStage stage) {
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(0, 1), width: 96, height: 12),
    _fill(const Color(0x33200818)),
  );
  switch (stage) {
    case PlantStage.seed:
      canvas
        ..save()
        ..translate(0, -68)
        ..rotate(0.35)
        ..drawOval(
          Rect.fromCenter(center: Offset.zero, width: 20, height: 28),
          _fill(const Color(0xFFB9783E)),
        )
        ..drawOval(
          Rect.fromCenter(center: const Offset(-3, -5), width: 6, height: 10),
          _fill(const Color(0xFFDDA566)),
        )
        ..restore();
    case PlantStage.sprout:
      _stalk(canvas, 0, 34, 4);
      _leaves(canvas, const [(0, -94, -0.75, 26), (0, -94, 0.75, 26)]);
    case PlantStage.leaves:
      _stalk(canvas, 0, 62, 5);
      _leaves(canvas, const [
        (0, -80, -1.2, 28),
        (0, -88, 1.2, 28),
        (0, -122, -0.6, 30),
        (0, -122, 0.6, 30),
      ]);
    case PlantStage.young:
      _stalk(canvas, 0, 100, 6);
      _leaves(canvas, const [
        (0, -76, -1.25, 34),
        (0, -82, 1.25, 34),
        (0, -108, -1.05, 34),
        (0, -116, 1.05, 34),
        (0, -160, -0.5, 32),
        (0, -160, 0.5, 32),
      ]);
    case PlantStage.sapling:
      _trunk(canvas, 8, 112);
      _canopy(canvas, const [
        (0, -164, 24),
        (-20, -146, 23),
        (20, -147, 23),
        (0, -132, 24),
      ]);
    case PlantStage.youngTree:
      _trunk(canvas, 11, 120, branches: 0.75);
      _canopy(canvas, const [
        (4, -188, 27),
        (-27, -174, 27),
        (31, -172, 27),
        (-44, -148, 25),
        (45, -146, 25),
        (-17, -140, 28),
        (18, -139, 28),
      ]);
    case PlantStage.fruitTree:
      _trunk(canvas, 13, 126, branches: 0.9);
      _canopy(canvas, const [
        (2, -208, 29),
        (-32, -196, 29),
        (35, -194, 29),
        (-56, -168, 29),
        (57, -166, 29),
        (0, -176, 34),
        (-32, -146, 28),
        (32, -145, 28),
        (0, -142, 28),
      ]);
      _fruits(canvas, const [
        (-58, -160),
        (54, -158),
        (-28, -186),
        (32, -184),
        (2, -152),
        (-2, -204),
        (-30, -138),
        (34, -136),
      ]);
    case PlantStage.greatTree:
      _trunk(canvas, 17, 130, branches: 1.15);
      _canopy(canvas, const [
        (0, -226, 30),
        (-36, -214, 31),
        (38, -212, 31),
        (-66, -188, 31),
        (67, -186, 31),
        (-20, -190, 34),
        (24, -188, 34),
        (-76, -156, 27),
        (77, -154, 27),
        (-46, -154, 31),
        (47, -153, 31),
        (0, -152, 33),
      ]);
      _fruits(canvas, const [
        (-78, -150),
        (76, -148),
        (-62, -182),
        (64, -180),
        (-34, -208),
        (36, -206),
        (-18, -178),
        (22, -174),
        (-44, -144),
        (46, -142),
        (0, -144),
        (2, -222),
      ]);
  }
  _pot(canvas);
}

void _stalk(Canvas canvas, double x, double h, double w) => canvas.drawPath(
  Path()
    ..moveTo(x * 0.25, -56)
    ..quadraticBezierTo(x * 0.35, -60 - h * 0.6, x, -62 - h),
  _line(_stem, w),
);

void _leaves(Canvas canvas, List<(double, double, double, double)> all) {
  for (final (x, y, angle, size) in all) {
    canvas
      ..save()
      ..translate(x, y)
      ..rotate(angle);
    final leaf = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(-size * 0.52, -size * 0.55, 0, -size * 1.3)
      ..quadraticBezierTo(size * 0.52, -size * 0.55, 0, 0)
      ..close();
    final half = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(size * 0.52, -size * 0.55, 0, -size * 1.3)
      ..close();
    canvas
      ..drawPath(leaf, _fill(_leaf))
      ..drawPath(half, _fill(_leafLight))
      ..drawLine(Offset.zero, Offset(0, -size * 0.95), _line(_stem, 1.8))
      ..restore();
  }
}

const _wood = Color(0xFF8A5A36);
const _woodDark = Color(0xFF6B4226);
const _woodLight = Color(0xFFB17C4E);

/// Se abre en raíces abajo y en dos ramas arriba.
void _trunk(Canvas canvas, double w, double top, {double branches = 0}) {
  if (branches > 0) {
    final b = branches;
    for (final side in const [-1.0, 1.0]) {
      canvas
        ..drawPath(
          Path()
            ..moveTo(0, -84)
            ..quadraticBezierTo(side * 14 * b, -104, side * 40 * b, -top - 14),
          _line(side < 0 ? _wood : _woodDark, 9 * b),
        )
        ..drawPath(
          Path()
            ..moveTo(side * 18 * b, -108)
            ..quadraticBezierTo(side * 20 * b, -120, side * 12 * b, -top - 12),
          _line(side < 0 ? _wood : _woodDark, 5 * b),
        );
    }
  }
  final trunk = Path()
    ..moveTo(-w * 1.9, -56)
    ..quadraticBezierTo(-w * 0.75, -64, -w * 0.72, -88)
    ..quadraticBezierTo(-w * 0.8, -104, -w * 0.55, -top - 8)
    ..lineTo(w * 0.55, -top - 8)
    ..quadraticBezierTo(w * 0.8, -104, w * 0.72, -88)
    ..quadraticBezierTo(w * 0.75, -64, w * 1.9, -56)
    ..close();
  canvas
    ..drawPath(trunk, _fill(_wood))
    ..save()
    ..clipPath(trunk)
    ..drawRect(
      Rect.fromLTRB(w * 0.18, -top - 10, w * 2, -56),
      _fill(_woodDark.withValues(alpha: 0.55)),
    )
    ..drawPath(
      Path()
        ..moveTo(-w * 0.45, -62)
        ..quadraticBezierTo(-w * 0.3, -88, -w * 0.36, -top),
      _line(_woodLight, w * 0.2),
    )
    ..drawPath(
      Path()
        ..moveTo(w * 0.1, -66)
        ..quadraticBezierTo(w * 0.22, -76, w * 0.08, -86),
      _line(_woodDark, 1.8),
    )
    ..drawPath(
      Path()
        ..moveTo(-w * 0.1, -92)
        ..quadraticBezierTo(w * 0.05, -100, -w * 0.06, -110),
      _line(_woodDark, 1.8),
    )
    ..restore();
}

const _shade = Color(0xFF2F7D46);
const _mid = Color(0xFF4FA552);
const _lit = Color(0xFF7CC65F);
const _shine = Color(0xFFB4E07F);

Path _blade(double size) => Path()
  ..moveTo(0, 0)
  ..quadraticBezierTo(-size * 0.5, -size * 0.5, 0, -size)
  ..quadraticBezierTo(size * 0.5, -size * 0.5, 0, 0)
  ..close();

void _bladeAt(
  Canvas canvas,
  Offset p,
  double angle,
  double size,
  Color color,
) => canvas
  ..save()
  ..translate(p.dx, p.dy)
  ..rotate(angle)
  ..drawPath(_blade(size), _fill(color))
  ..restore();

/// La copa: primero toda la sombra, después la masa de hojas y al final la
/// luz, que viene de arriba a la izquierda. Así se ve como una sola.
void _canopy(Canvas canvas, List<(double, double, double)> clumps) {
  Iterable<(int, Offset, double)> each() =>
      clumps.indexed.map((e) => (e.$1, Offset(e.$2.$1, e.$2.$2), e.$2.$3));
  for (final (n, c, r) in each()) {
    for (var i = 0; i < 14; i++) {
      final angle = i * pi / 7 + n * 0.37;
      _bladeAt(
        canvas,
        c + Offset(sin(angle), -cos(angle)) * (r - 4),
        angle + (i.isEven ? 0.5 : -0.5),
        14,
        i % 3 == 0 ? _mid : _shade,
      );
    }
    canvas.drawCircle(c, r, _fill(_shade));
  }
  for (final (_, c, r) in each()) {
    canvas.drawCircle(c + Offset(-r * 0.1, -r * 0.14), r * 0.88, _fill(_mid));
  }
  for (final (n, c, r) in each()) {
    // Hojas en sombra bajo cada ramo.
    for (final (dx, dy, t) in const [
      (0.62, 0.3, 1.5),
      (0.4, 0.62, 0.9),
      (0.02, 0.74, 0.2),
      (-0.38, 0.62, -0.6),
    ]) {
      _bladeAt(
        canvas,
        c + Offset(dx * r, dy * r),
        t + n * 0.2,
        r * 0.42,
        _shade,
      );
    }
  }
  for (final (n, c, r) in each()) {
    for (final (dx, dy, t) in const [
      (-0.5, 0.1, -1.2),
      (-0.56, -0.24, -0.9),
      (-0.3, -0.5, -0.5),
      (0.04, -0.52, 0.1),
      (0.34, -0.34, 0.8),
      (-0.18, -0.12, -0.7),
      (0.12, 0.02, 0.5),
      (0.36, 0.08, 1.2),
    ]) {
      _bladeAt(
        canvas,
        c + Offset(dx * r, dy * r),
        t + (n.isEven ? 0.15 : -0.15),
        r * 0.5,
        _lit,
      );
    }
    for (final (dx, dy, t) in const [
      (-0.44, -0.3, -0.8),
      (-0.14, -0.5, -0.2),
      (0.12, -0.3, 0.5),
    ]) {
      _bladeAt(canvas, c + Offset(dx * r, dy * r), t, r * 0.32, _shine);
    }
  }
}

void _fruits(Canvas canvas, List<(double, double)> all) {
  for (final (x, y) in all) {
    canvas
      ..drawCircle(Offset(x + 0.8, y + 1.4), 9, _fill(const Color(0x55204A20)))
      ..drawCircle(Offset(x, y), 8.6, _fill(const Color(0xFFE8701C)))
      ..drawCircle(Offset(x - 1, y - 1.2), 7, _fill(const Color(0xFFFF9A33)))
      ..drawCircle(Offset(x - 3, y - 3.4), 2.2, _fill(const Color(0xFFFFE0A8)))
      ..drawLine(
        Offset(x, y - 8),
        Offset(x + 0.6, y - 12),
        _line(_woodDark, 1.8),
      );
    _bladeAt(canvas, Offset(x + 0.4, y - 10), 1.1, 9, _shine);
  }
}

void _pot(Canvas canvas) {
  final body = Path()
    ..moveTo(-38, -50)
    ..lineTo(-29, -7)
    ..quadraticBezierTo(-27, 0, -19, 0)
    ..lineTo(19, 0)
    ..quadraticBezierTo(27, 0, 29, -7)
    ..lineTo(38, -50)
    ..close();
  canvas
    ..drawPath(body, _fill(const Color(0xFFF58A4B)))
    ..drawPath(
      Path()
        ..moveTo(38, -50)
        ..lineTo(29, -7)
        ..quadraticBezierTo(27, 0, 19, 0)
        ..lineTo(6, 0)
        ..quadraticBezierTo(20, -20, 22, -50)
        ..close(),
      _fill(const Color(0xFFD9531E)),
    )
    ..drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-44, -62, 44, -46),
        const Radius.circular(7),
      ),
      _fill(const Color(0xFFFFB07A)),
    )
    ..drawOval(
      Rect.fromCenter(center: const Offset(-11, -29), width: 5.5, height: 7.5),
      _fill(_ink),
    )
    ..drawOval(
      Rect.fromCenter(center: const Offset(11, -29), width: 5.5, height: 7.5),
      _fill(_ink),
    )
    ..drawPath(
      Path()
        ..moveTo(-6, -21)
        ..quadraticBezierTo(0, -14, 6, -21),
      _line(_ink, 2.6),
    )
    ..drawOval(
      Rect.fromCenter(center: const Offset(-19, -22), width: 8, height: 5),
      _fill(const Color(0x99FF6F61)),
    )
    ..drawOval(
      Rect.fromCenter(center: const Offset(19, -22), width: 8, height: 5),
      _fill(const Color(0x99FFB09A)),
    );
}
