import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/month/presentation/month_cubit.dart';

/// La rueda del mes: un anillo por meta y un sector por día (RF-14.1).
///
/// Deja libre el cuarto de arriba a la izquierda para los nombres.
class MonthWheel extends StatelessWidget {
  const MonthWheel({
    required this.summary,
    required this.focus,
    required this.onDay,
    super.key,
  });

  final MonthSummary summary;
  final MonthFocus focus;
  final ValueChanged<int> onDay;

  void _pick(Offset at, Size size, {required bool isDrag}) {
    final scale = size.width / _Geometry.side;
    final from = at / scale - _Geometry.center;
    final angle = (atan2(from.dx, -from.dy) + 2 * pi) % (2 * pi);
    // En el centro no se distingue el día. Con el dedo ya en marcha, da igual.
    if (angle >= _Geometry.sweep) return;
    if (!isDrag && from.distance < _Geometry.inner - 6) return;
    final day = (angle / _Geometry.sweep * summary.month.days).floor() + 1;
    onDay(min(day, summary.lastDay));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final texts = AppLocalizations.of(context);
    return Semantics(
      image: true,
      label: texts.monthWheel,
      child: AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (context, box) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: (details) =>
                _pick(details.localPosition, box.biggest, isDrag: false),
            onHorizontalDragUpdate: (details) =>
                _pick(details.localPosition, box.biggest, isDrag: true),
            // Cada mes se dibuja del día 1 al último.
            child: TweenAnimationBuilder<double>(
              key: ValueKey(summary.month),
              tween: Tween(begin: 0, end: 1),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 1100),
              curve: Curves.easeOutCubic,
              builder: (context, shown, _) => CustomPaint(
                painter: _WheelPainter(
                  summary: summary,
                  focus: focus,
                  shown: shown,
                  colors: theme.colorScheme,
                  goalColors: theme.extension<GoalColors>()!,
                  number: theme.textTheme.titleLarge!,
                  label: theme.textTheme.bodySmall!,
                  fulfilled: texts.fulfilledCaption,
                  thatDay: texts.thatDayCaption,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Medidas sobre un cuadrado de 366.
abstract final class _Geometry {
  static const side = 366.0;
  static const center = Offset(side / 2, side / 2);
  static const outer = 150.0;
  static const inner = 40.0;
  static const sweep = 1.5 * pi;

  static Offset at(double radius, double angle) =>
      center + Offset(sin(angle), -cos(angle)) * radius;
}

class _WheelPainter extends CustomPainter {
  _WheelPainter({
    required this.summary,
    required this.focus,
    required this.shown,
    required this.colors,
    required this.goalColors,
    required this.number,
    required this.label,
    required this.fulfilled,
    required this.thatDay,
  });

  final MonthSummary summary;
  final MonthFocus focus;

  /// Cuánto se dibujó ya, de 0 a 1.
  final double shown;
  final ColorScheme colors;
  final GoalColors goalColors;
  final TextStyle number;
  final TextStyle label;
  final String fulfilled;
  final String thatDay;

  static const _gold = Color(0xFFFFC83D);

  double get _perDay => _Geometry.sweep / summary.month.days;

  double _middle(int day) => _perDay * (day - 0.5);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / _Geometry.side);
    final goals = summary.onWheel.toList();
    final day = switch (focus) {
      DayFocus(:final day) => day,
      GoalFocus() => null,
    };
    if (day != null) _sector(canvas, day);
    final pitch = min(24.0, (_Geometry.outer - _Geometry.inner) / goals.length);
    final picked = switch (focus) {
      GoalFocus(:final goal?) when goals.contains(goal) => goal,
      _ => null,
    };
    for (final (index, goal) in goals.indexed) {
      _ring(
        canvas,
        goal,
        _Geometry.outer - pitch * (index + 0.5),
        width: min(13, pitch * 0.64),
        faded: picked != null && picked != goal,
        picked: picked == goal,
      );
    }
    _suns(canvas);
    _numbers(canvas, day);
    if (day != null) _hand(canvas, day);
    _middleText(canvas, day);
    canvas.restore();
  }

  void _sector(Canvas canvas, int day) => canvas.drawArc(
    Rect.fromCircle(
      center: _Geometry.center,
      radius: (_Geometry.outer + _Geometry.inner) / 2,
    ),
    _perDay * (day - 1) - pi / 2,
    _perDay,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 130
      ..color = colors.surfaceContainerHighest,
  );

  void _ring(
    Canvas canvas,
    GoalMonth goal,
    double radius, {
    required double width,
    required bool faded,
    required bool picked,
  }) {
    final accent = goalColors.accent(goal.order);
    final track = Color.lerp(colors.surface, colors.outlineVariant, 0.75)!;
    Color soften(Color color) =>
        faded ? Color.lerp(colors.surface, color, 0.18)! : color;

    void arc(int from, int to, Color color, double stroke) {
      final cap = stroke / 2 / radius;
      var start = _perDay * (from - 1) + cap;
      var end = _perDay * to - cap;
      if (end <= start) start = end = (start + end) / 2;
      canvas.drawArc(
        Rect.fromCircle(center: _Geometry.center, radius: radius),
        start - pi / 2,
        max(end - start, 0.002),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke
          ..color = soften(color),
      );
    }

    final days = summary.month.days;
    arc(1, summary.lastDay, track, width);
    if (summary.lastDay < days) {
      final future = Color.lerp(colors.surface, track, 0.45)!;
      arc(summary.lastDay + 1, days, future, width);
    }

    // Los días seguidos forman un trazo. Uno libre no corta el recorrido: lo
    // cruza una línea fina.
    final last = (summary.lastDay * shown).ceil();
    int? start;
    int? previous;
    for (var day = 1; day <= last + 1; day++) {
      final mark = day > last ? DayMark.open : goal.marks[day - 1];
      if (mark.isFulfilled) {
        if (start == null) {
          start = day;
          if (previous != null) arc(previous, day, accent, 2.5);
        }
        previous = day;
        continue;
      }
      if (start != null) arc(start, day - 1, accent, width);
      start = null;
      if (mark == DayMark.open) previous = null;
    }
    // Un descanso es un punto hueco.
    for (var day = 1; day <= last; day++) {
      if (goal.marks[day - 1] != DayMark.rest) continue;
      canvas.drawCircle(
        _Geometry.at(radius, _middle(day)),
        width * 0.24,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = soften(accent),
      );
    }
    for (var day = 1; day <= last; day++) {
      if (goal.marks[day - 1] != DayMark.minimal) continue;
      canvas.drawCircle(
        _Geometry.at(radius, _middle(day)),
        width * 0.26,
        Paint()..color = colors.surface,
      );
    }
    _text(
      canvas,
      goal.goal.details.text,
      label.copyWith(
        color: colors.onSurface.withValues(alpha: faded ? 0.45 : 1),
        fontVariations: [FontVariation.weight(picked ? 800 : 600)],
      ),
      Offset(174, _Geometry.center.dy - radius),
      align: 1,
      maxWidth: 160,
    );
  }

  void _suns(Canvas canvas) {
    final outline = colors.brightness == Brightness.light
        ? const Color(0xFF9A6200)
        : _gold;
    for (final day in summary.sunnyDays) {
      // Aparecen cuando la rueda llega a su día.
      final grown = ((shown * summary.month.days - day) / 3).clamp(0.0, 1.0);
      if (grown == 0 && shown < 1) continue;
      final radius = lerpDouble(0, 4.4, shown == 1 ? 1 : grown)!;
      final at = _Geometry.at(_Geometry.outer + 6, _middle(day));
      canvas
        ..drawCircle(at, radius, Paint()..color = _gold)
        ..drawCircle(
          at,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = outline,
        );
    }
  }

  void _numbers(Canvas canvas, int? selected) {
    for (final day in {1, 5, 10, 15, 20, 25, summary.month.days}) {
      if (selected != null && (selected - day).abs() <= 1) continue;
      _text(
        canvas,
        '$day',
        label.copyWith(
          color: colors.onSurfaceVariant,
          fontVariations: const [FontVariation.weight(700)],
        ),
        _Geometry.at(_Geometry.outer + 21, _middle(day)),
      );
    }
  }

  void _hand(Canvas canvas, int day) {
    final angle = _middle(day);
    final from = _Geometry.at(_Geometry.inner + 2, angle);
    final to = _Geometry.at(_Geometry.outer + 19, angle);
    canvas
      ..drawLine(
        from,
        to,
        Paint()
          ..strokeWidth = 5
          ..color = colors.surface,
      )
      ..drawLine(
        from,
        to,
        Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = colors.primary,
      )
      ..drawCircle(to, 13, Paint()..color = colors.primary);
    _text(
      canvas,
      '$day',
      label.copyWith(
        color: colors.onPrimary,
        fontVariations: const [FontVariation.weight(800)],
      ),
      to,
    );
  }

  void _middleText(Canvas canvas, int? day) {
    final big = switch (focus) {
      DayFocus(:final day) => '${summary.doneOn(day)}/${summary.dueOn(day)}',
      GoalFocus(:final goal) => '${goal?.fulfilled ?? summary.fulfilled}',
    };
    _text(
      canvas,
      big,
      number.copyWith(color: colors.onSurface, fontSize: 25, height: 1),
      _Geometry.center - const Offset(0, 4),
    );
    _text(
      canvas,
      day == null ? fulfilled : thatDay,
      label.copyWith(
        color: colors.onSurfaceVariant,
        fontSize: 12,
        height: 1,
        fontVariations: const [FontVariation.weight(700)],
      ),
      _Geometry.center + const Offset(0, 14),
    );
  }

  /// [align] es 0 para centrar en [at] y 1 para terminar ahí.
  void _text(
    Canvas canvas,
    String text,
    TextStyle style,
    Offset at, {
    int align = 0,
    double maxWidth = double.infinity,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    painter
      ..paint(
        canvas,
        at - Offset(painter.width * (align == 1 ? 1 : 0.5), painter.height / 2),
      )
      ..dispose();
  }

  @override
  bool shouldRepaint(_WheelPainter old) =>
      old.summary != summary ||
      old.focus != focus ||
      old.shown != shown ||
      old.colors != colors;
}
