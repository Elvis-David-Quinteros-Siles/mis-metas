import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/sol/sol_painter.dart';
import 'package:mismetas/app/sol/sol_pose.dart';

const _res = '../../android/app/src/main/res';

/// Un icono adaptable mide 108 dp y solo se ven con seguridad los 66 del
/// centro. A 4 píxeles por dp son 432.
const _size = Size.square(432);
const _center = Offset(216, 200);
const _radius = 82.0;

const _pose = SolPose(
  eyes: SolEyes.open,
  mouth: SolMouth.laugh,
  brows: SolBrows.raised,
  left: SolHand(Offset(-40, 52), 0.2),
  right: SolHand(Offset(40, 52), -0.2),
  eyeSize: 1.12,
);

Path _hill(double left, double top, double right) => Path()
  ..moveTo(0, left)
  ..quadraticBezierTo(216, top, 432, right)
  ..lineTo(432, 432)
  ..lineTo(0, 432)
  ..close();

void _background(Canvas canvas) => canvas.drawRect(
  Offset.zero & _size,
  Paint()
    ..shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF5B1F63), Color(0xFFB23C6A)],
    ).createShader(Offset.zero & _size),
);

void _foreground(Canvas canvas) {
  canvas.drawPath(
    _hill(268, 250, 282),
    Paint()..color = const Color(0xFFF58A4B),
  );
  paintSol(canvas, _center, _radius, pose: _pose, seconds: 0, life: 0);
  canvas.drawPath(
    _hill(312, 256, 300),
    Paint()..color = const Color(0xFFDB3A5E),
  );
}

/// Android usa solo la silueta y le pone el color del tema.
void _monochrome(Canvas canvas) {
  final white = Paint()..color = const Color(0xFFFFFFFF);
  final hole = Paint()..blendMode = BlendMode.clear;
  Paint line(double width) => Paint()
    ..blendMode = BlendMode.clear
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = width;
  canvas
    ..saveLayer(Offset.zero & _size, Paint())
    ..save()
    ..translate(_center.dx, _center.dy);
  final ray = Path()
    ..moveTo(-15, -92)
    ..quadraticBezierTo(-10, -106, 0, -120)
    ..quadraticBezierTo(10, -106, 15, -92)
    ..close();
  for (var i = 0; i < 12; i++) {
    // Los rayos de abajo quedan detrás de la colina.
    if (i < 5 || i > 7) canvas.drawPath(ray, white);
    canvas.rotate(pi / 6);
  }
  canvas
    ..drawCircle(Offset.zero, 82, white)
    ..drawOval(
      Rect.fromCenter(center: const Offset(-28, -8), width: 20, height: 28),
      hole,
    )
    ..drawOval(
      Rect.fromCenter(center: const Offset(28, -8), width: 20, height: 28),
      hole,
    )
    ..drawPath(
      Path()
        ..moveTo(-24, 24)
        ..quadraticBezierTo(0, 48, 24, 24),
      line(9),
    )
    ..restore();
  final hill = _hill(312, 256, 300);
  canvas
    ..drawPath(hill, line(18))
    ..drawPath(hill, white)
    ..restore();
}

class _Layer extends CustomPainter {
  const _Layer(this.draw);

  final void Function(Canvas) draw;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas);

  @override
  bool shouldRepaint(_Layer oldDelegate) => false;
}

void main() {
  for (final (name, draw) in [
    ('background', _background),
    ('foreground', _foreground),
    ('monochrome', _monochrome),
  ]) {
    testWidgets('rf15.7 el icono es Sol: $name', (tester) async {
      tester.view
        ..physicalSize = _size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(child: CustomPaint(painter: _Layer(draw))),
      );
      await expectLater(
        find.byType(RepaintBoundary),
        matchesGoldenFile('$_res/mipmap-xxxhdpi/ic_launcher_$name.png'),
      );
    });
  }

  test('rf15.7 Android usa las tres capas y no queda el icono de Flutter', () {
    const res = 'android/app/src/main/res';
    final icon = File('$res/mipmap-anydpi-v26/ic_launcher.xml')
        .readAsStringSync();
    for (final layer in ['background', 'foreground', 'monochrome']) {
      expect(icon, contains('@mipmap/ic_launcher_$layer'));
    }
    expect(File('$res/mipmap-xxxhdpi/ic_launcher.png').existsSync(), isFalse);
  });
}
