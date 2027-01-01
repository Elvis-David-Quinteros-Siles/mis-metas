import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/presentation/mood_sun.dart';

/// El sobre de una carta, con el sello de Sol mientras está cerrado. Lo que
/// pasa lo dice el texto de al lado, así que el dibujo no se lee.
class Envelope extends StatelessWidget {
  const Envelope({required this.size, this.isOpen = false, super.key});

  /// El ancho. Abierto es casi cuadrado.
  final double size;
  final bool isOpen;

  @override
  Widget build(BuildContext context) => isOpen
      ? CustomPaint(
          size: Size(size, size * 0.95),
          painter: const _OpenPainter(),
        )
      : CustomPaint(
          size: Size(size, size * 0.75),
          painter: const _ClosedPainter(),
          child: SizedBox(
            width: size,
            height: size * 0.75,
            child: Align(
              alignment: const Alignment(0, 0.3),
              child: MoodSun(Mood.happy, size: size * 0.42),
            ),
          ),
        );
}

const _rose = Color(0xFFF7C9D6);
const _pale = Color(0xFFFFE6EC);
const _bright = Color(0xFFE9587A);
const _wine = Color(0xFFC4365C);

Paint _line(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Los dos están dibujados en un cuadro de 200 de ancho.
const _box = 200.0;

class _ClosedPainter extends CustomPainter {
  const _ClosedPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final flap = Path()
      ..moveTo(14, 22)
      ..lineTo(92, 84)
      ..quadraticBezierTo(100, 90, 108, 84)
      ..lineTo(186, 22)
      ..close();
    final paper = RRect.fromLTRBR(10, 14, 190, 138, const Radius.circular(14));
    canvas
      ..scale(size.width / _box)
      ..drawRRect(paper, Paint()..color = _pale)
      ..drawLine(const Offset(14, 130), const Offset(80, 76), _line(_rose, 4))
      ..drawLine(const Offset(186, 130), const Offset(120, 76), _line(_rose, 4))
      ..drawPath(flap, Paint()..color = _rose)
      ..drawRRect(paper, _line(_rose, 4));
  }

  @override
  bool shouldRepaint(_ClosedPainter old) => false;
}

class _OpenPainter extends CustomPainter {
  const _OpenPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / _box)
      ..drawPath(
        Path()
          ..moveTo(14, 92)
          ..lineTo(100, 24)
          ..lineTo(186, 92)
          ..close(),
        Paint()..color = _wine,
      )
      ..drawRRect(
        RRect.fromLTRBR(34, 44, 166, 154, const Radius.circular(8)),
        Paint()..color = Colors.white,
      );
    for (final (y, end) in [(66.0, 148.0), (82.0, 148.0), (98.0, 112.0)]) {
      canvas.drawLine(
        Offset(52, y),
        Offset(end, y),
        _line(const Color(0xFFE7D3DD), 6),
      );
    }
    canvas
      ..drawPath(
        Path()
          ..moveTo(14, 92)
          ..lineTo(100, 146)
          ..lineTo(186, 92)
          ..lineTo(186, 170)
          ..quadraticBezierTo(186, 182, 174, 182)
          ..lineTo(26, 182)
          ..quadraticBezierTo(14, 182, 14, 170)
          ..close(),
        Paint()..color = _bright,
      )
      ..drawLine(const Offset(20, 176), const Offset(84, 124), _line(_wine, 4))
      ..drawLine(
        const Offset(180, 176),
        const Offset(116, 124),
        _line(_wine, 4),
      );
  }

  @override
  bool shouldRepaint(_OpenPainter old) => false;
}
