import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/sol/sol_painter.dart';
import 'package:mismetas/app/sol/sol_pose.dart';
import 'package:mismetas/app/theme.dart';

export 'package:mismetas/app/sol/sol_pose.dart'
    show SolMood, SolPose, SolProp, solMood, solStage;

enum SolPlace {
  /// Grande y en el centro.
  center,

  /// A la derecha, para dejar sitio al texto.
  corner,

  /// Sobre una ladera, al final del sendero de una meta.
  summit,

  /// Solo Sol, sin paisaje.
  alone,
}

/// El paisaje con Sol. Detrás de [child], que decide el tamaño.
class SolScene extends StatefulWidget {
  const SolScene({
    required this.stage,
    required this.mood,
    required this.child,
    this.place = SolPlace.center,
    this.look = Offset.zero,
    this.sheet = true,
    super.key,
  });

  /// El alto de la ladera con [SolPlace.summit].
  static const slope = 170.0;

  /// Cuánto se mueve antes de descansar, para no gastar batería (S-46).
  @visibleForTesting
  static Duration livelyTime = const Duration(seconds: 30);

  /// De 0 (noche) a 5 (día de sol). Ver [solStage].
  final int stage;
  final SolMood mood;
  final SolPlace place;

  /// Hacia dónde mira con [SolMood.watching].
  final Offset look;

  /// Termina en una hoja redondeada del color de la pantalla. Si no, en la
  /// montaña cercana.
  final bool sheet;
  final Widget child;

  @override
  State<SolScene> createState() => _SolSceneState();
}

/// Todo lo que cambia poco a poco entre dos momentos.
@immutable
class _Look {
  const _Look({
    required this.sky,
    required this.lift,
    required this.night,
    required this.pose,
  });

  final SkyStage sky;

  /// Altura de Sol: 0 junto a las montañas y 1 arriba.
  final double lift;

  /// Cuánto se ven las estrellas en lugar de las nubes.
  final double night;
  final SolPose pose;

  static _Look lerp(_Look a, _Look b, double t) {
    final eased = Curves.easeOut.transform(t);
    return _Look(
      sky: SkyStage.lerp(a.sky, b.sky, eased),
      lift: a.lift + (b.lift - a.lift) * Curves.easeOutBack.transform(t),
      night: a.night + (b.night - a.night) * eased,
      pose: SolPose.lerp(a.pose, b.pose, min(1, eased * 1.6)),
    );
  }
}

class _SolSceneState extends State<SolScene> with TickerProviderStateMixin {
  late final _change = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late final _party = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final _alive = AnimationController(
    vsync: this,
    duration: SolScene.livelyTime,
  );

  _Look? _from;
  late _Look _to;
  bool _still = false;

  /// Segundos de movimiento anteriores al último cambio: así no da saltos.
  double _before = 0;

  _Look get _target {
    final sky = Theme.of(context).extension<SkyColors>()!;
    return _Look(
      sky: sky.stages[widget.stage],
      // La luna sale de noche, y el libro tiene que verse.
      lift: switch (widget.mood) {
        SolMood.moon || SolMood.reading => 1,
        _ => widget.stage / 5,
      },
      night: sky.alwaysNight || widget.stage < 2 ? 1 : 0,
      pose: SolPose.of(widget.mood, look: widget.look),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_from == null) {
      // Al abrir la pantalla, Sol sale de detrás de las montañas.
      _to = _target;
      _from = _Look(
        sky: _to.sky,
        lift: _to.lift - 0.8,
        night: _to.night,
        pose: _to.pose,
      );
      _start();
    } else {
      _moveTo(_target);
    }
  }

  @override
  void didUpdateWidget(SolScene old) {
    super.didUpdateWidget(old);
    if (old.stage == widget.stage &&
        old.mood == widget.mood &&
        old.look == widget.look) {
      return;
    }
    _moveTo(_target);
    if (old.mood != SolMood.party && widget.mood == SolMood.party && !_still) {
      _party.forward(from: 0);
    }
  }

  void _moveTo(_Look target) {
    _from = _Look.lerp(_from!, _to, _change.value);
    _to = target;
    _start();
  }

  void _start() {
    if (_still) {
      _change.value = 1;
      _alive.value = 1;
      _party.value = 0;
      return;
    }
    _change.forward(from: 0);
    if (SolScene.livelyTime == Duration.zero) {
      _alive.value = 1;
    } else {
      _before = _alive.isAnimating ? _seconds : 0;
      _alive.forward(from: 0);
    }
  }

  double get _seconds =>
      _before +
      _alive.value *
          SolScene.livelyTime.inMilliseconds /
          Duration.millisecondsPerSecond;

  /// Se apaga poco a poco en el último segundo.
  double get _life {
    if (_alive.value == 1) return 0;
    final left =
        (1 - _alive.value) *
        SolScene.livelyTime.inMilliseconds /
        Duration.millisecondsPerSecond;
    return min(1, left);
  }

  @override
  void dispose() {
    _change.dispose();
    _party.dispose();
    _alive.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: ScenePainter._(
      this,
      ground: widget.sheet ? Theme.of(context).colorScheme.surface : null,
      place: widget.place,
      top: MediaQuery.paddingOf(context).top,
    ),
    // Dibujar a Sol no obliga a dibujar otra vez el texto, ni al revés.
    child: RepaintBoundary(child: widget.child),
  );
}

class ScenePainter extends CustomPainter {
  ScenePainter._(
    this._scene, {
    required this.ground,
    required this.place,
    required this.top,
  }) : super(
         repaint: Listenable.merge([
           _scene._change,
           _scene._party,
           _scene._alive,
         ]),
       );

  final _SolSceneState _scene;
  final Color? ground;
  final SolPlace place;

  /// Lo que ocupa la barra de estado.
  final double top;

  static const _corner = 28.0;

  @visibleForTesting
  double get lift => _look.lift;

  @visibleForTesting
  SolPose get pose => _look.pose;

  _Look get _look =>
      _Look.lerp(_scene._from!, _scene._to, _scene._change.value);

  @override
  void paint(Canvas canvas, Size size) {
    final look = _look;
    final sky = look.sky;
    final seconds = _scene._seconds;
    final life = _scene._life;
    final (sun, radius, hills) = _layout(size, look.lift);
    final isAlone = place == SolPlace.alone;
    canvas.save();
    if (!isAlone) {
      canvas
        ..clipRect(Offset.zero & size)
        ..drawRect(Offset.zero & size, Paint()..color = sky.sky);
      _stars(canvas, size, look.night, seconds, life);
      _clouds(canvas, size, 1 - look.night, seconds, life);
    }
    canvas.drawCircle(
      sun,
      radius * (1.68 + 0.06 * life * sin(2 * pi * seconds / 5)),
      Paint()
        ..color = isAlone
            ? const Color(0xFFFFC83D).withValues(alpha: 0.2)
            : Color.lerp(
                sky.sky,
                const Color(0xFFFFF3CF),
                0.4 - 0.24 * look.night,
              )!,
    );
    paintSol(
      canvas,
      sun,
      radius,
      pose: look.pose,
      seconds: seconds,
      life: life,
    );
    if (isAlone) return canvas.restore();
    _confetti(canvas, size);
    final climbs = place == SolPlace.summit;
    for (final (color, ridge) in [
      (
        sky.far,
        climbs
            ? const [(0.0, 0.62), (0.5, 0.4), (1.0, 0.08)]
            : const [(0.0, 0.35), (0.3, 0.02), (0.7, 0.42), (1.0, 0.1)],
      ),
      (
        sky.near,
        climbs
            ? const [(0.0, 0.6), (0.5, 0.64), (1.0, 0.54)]
            : const [(0.0, 0.42), (0.45, 0.64), (1.0, 0.38)],
      ),
    ]) {
      canvas.drawPath(_hills(size, hills, ridge), Paint()..color = color);
    }
    if (ground case final ground?) {
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          0,
          size.height - _corner + 4,
          size.width,
          size.height + _corner,
          topLeft: const Radius.circular(_corner),
          topRight: const Radius.circular(_corner),
        ),
        Paint()..color = ground,
      );
    }
    canvas.restore();
  }

  /// Dónde está Sol, su radio y el alto de las montañas.
  (Offset, double, double) _layout(Size size, double lift) => switch (place) {
    SolPlace.corner => (
      // Nunca tan arriba que tape los botones.
      Offset(
        size.width - 78,
        max(size.height - 92 - 66 * lift, min(size.height - 92, top + 110)),
      ),
      36,
      82,
    ),
    SolPlace.summit => (
      Offset(size.width - 58, size.height - SolScene.slope - 10),
      32,
      SolScene.slope,
    ),
    SolPlace.alone => (size.center(Offset.zero), size.shortestSide * 0.28, 0),
    SolPlace.center => () {
      final radius = min(size.width * 0.2, size.height * 0.2);
      return (
        Offset(size.width / 2, size.height - radius * (1.78 + 0.55 * lift)),
        radius,
        radius * 1.45,
      );
    }(),
  };

  void _stars(
    Canvas canvas,
    Size size,
    double shown,
    double seconds,
    double life,
  ) {
    if (shown <= 0) return;
    const places = [
      (0.10, 0.33, 2.0), (0.25, 0.45, 1.6), (0.38, 0.28, 2.2), //
      (0.55, 0.20, 1.6), (0.67, 0.41, 2.0), (0.81, 0.31, 2.2),
      (0.91, 0.48, 1.6), (0.49, 0.52, 1.4),
    ];
    for (final (i, (x, y, radius)) in places.indexed) {
      // A la izquierda va el texto.
      if (place != SolPlace.center && x < 0.5) continue;
      final twinkle = 1 - life * 0.35 * (1 + sin(seconds * 1.7 + i * 1.3));
      canvas.drawCircle(
        Offset(size.width * x, size.height * y),
        radius,
        Paint()
          ..color = const Color(0xFFFFF4D2).withValues(alpha: shown * twinkle),
      );
    }
  }

  void _clouds(
    Canvas canvas,
    Size size,
    double shown,
    double seconds,
    double life,
  ) {
    // Con texto encima lo taparían.
    if (shown <= 0 || place != SolPlace.center) return;
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.45 * shown);
    const places = [(0.06, 0.42, 1.0, 15.0), (0.76, 0.3, 0.9, 19.0)];
    for (final (x, y, scale, period) in places) {
      final drift = life * 10 * sin(2 * pi * seconds / period);
      canvas
        ..save()
        ..translate(size.width * x + drift, size.height * y)
        ..scale(scale)
        ..drawPath(_cloud, paint)
        ..restore();
    }
  }

  static final _cloud = Path()
    ..moveTo(12, 26)
    ..arcToPoint(const Offset(14, 4), radius: const Radius.circular(11))
    ..arcToPoint(const Offset(44, 2), radius: const Radius.circular(16))
    ..arcToPoint(const Offset(52, 26), radius: const Radius.circular(12))
    ..close();

  /// Cae una sola vez, al cumplir todo.
  void _confetti(Canvas canvas, Size size) {
    final moment = _scene._party.value;
    if (moment == 0 || moment == 1) return;
    const colors = [
      Color(0xFFB8234A), Color(0xFFFFFFFF), //
      Color(0xFF93358D), Color(0xFFD9531E),
    ];
    final random = Random(7);
    for (var i = 0; i < 28; i++) {
      final x = random.nextDouble();
      final start = random.nextDouble() * 0.35;
      final turns = random.nextDouble() * 8 - 4;
      final fall = ((moment - start) / (1 - start)).clamp(0.0, 1.0);
      if (fall == 0) continue;
      canvas
        ..save()
        ..translate(
          size.width * x + 14 * sin(fall * 6 + i),
          size.height * (fall * 1.1 - 0.1),
        )
        ..rotate(turns * fall)
        ..drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-4, -6, 8, 12),
            const Radius.circular(3),
          ),
          Paint()
            ..color = colors[i % 4].withValues(alpha: 1 - fall * fall * fall),
        )
        ..restore();
    }
  }

  /// Cerros suaves que pasan por las cimas y los valles de [ridge].
  static Path _hills(Size size, double height, List<(double, double)> ridge) {
    final top = size.height - height;
    Offset at((double, double) point) =>
        Offset(size.width * point.$1, top + height * point.$2);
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
  bool shouldRepaint(ScenePainter old) =>
      old.ground != ground || old.place != place || old.top != top;
}
