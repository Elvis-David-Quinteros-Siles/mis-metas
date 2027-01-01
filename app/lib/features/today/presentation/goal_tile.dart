import 'dart:math';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/goals/presentation/rhythm_cards.dart';

/// Una meta del día. Un toque la marca o la desmarca; si tiene cantidad, suma
/// uno (RF-20.2).
class GoalTile extends StatelessWidget {
  const GoalTile({
    required this.goal,
    required this.order,
    required this.date,
    required this.today,
    required this.onToggle,
    required this.onAdd,
    required this.onAmount,
    required this.onMinimal,
    required this.onOpen,
    required this.onRaise,
    this.canOffer = true,
    this.onTimer,
    this.clock,
    this.challenge,
    this.number,
    this.useMinimal = false,
    super.key,
  });

  final TrackedGoal goal;

  /// Su lugar entre todas las metas, que decide el color (S-48).
  final int order;
  final LocalDate date;
  final LocalDate today;

  /// Su lugar en el orden de hoy, y si conviene la versión corta (RF-23.6).
  final int? number;
  final bool useMinimal;

  /// Días cumplidos y total de su reto (RF-19.3).
  final (int, int)? challenge;
  final VoidCallback onToggle;
  final ValueChanged<int> onAdd;

  /// Abre la hoja de la cantidad.
  final VoidCallback onAmount;

  /// Empieza el tiempo o abre el que está en marcha. Nulo si no hay.
  final VoidCallback? onTimer;

  /// «Quedan 12:30», si es el que está en marcha.
  final String? clock;
  final VoidCallback onMinimal;
  final VoidCallback onOpen;

  /// Falso si Hoy ya ofrece otra cosa (RF-33.6).
  final bool canOffer;

  /// Responde a la propuesta de subir (RF-29.2).
  final void Function({required bool accepted}) onRaise;

  String? _minutes(AppLocalizations texts) =>
      switch (goal.goal.details.measure) {
        Minutes(:final minutes) => texts.minutesText(minutes),
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final palette = theme.extension<GoalColors>()!;
    final accent = palette.accent(max(0, order));
    final fulfilled = goal.isFulfilledOn(date);
    final isMinimal = goal.statusOn(date) == CheckInStatus.minimal;
    final streak = texts.streakText(goal, today);
    final quitting = goal.goal.details.quitting;
    final week = goal.goal.weeklyTimesOn(date) == null
        ? null
        : goal.weekOn(date);
    final offer = date == today && canOffer ? goal.raiseOffer(today) : null;
    final minimal = goal.goal.details.minimalVersion;
    final rescue = date == today && goal.needsRescue(today);
    final target = goal.targetOn(date, today);
    final amount = goal.amountOn(date);
    // Un día completado antes de ponerle cantidad no tiene nada que contar.
    final counts =
        target != null &&
        (amount >= target || goal.statusOn(date) != CheckInStatus.done);
    final details = [
      if (quitting) texts.quitProgress(goal.fulfilledDays),
      if (quitting && fulfilled) texts.oneMoreDay,
      ?(clock ?? _minutes(texts)),
      if (counts) texts.amountText(amount, target, goal.goal.details.measure),
      if (rescue) minimal == null ? texts.rescue : texts.rescueWithMinimal,
      ?goal.goal.details.cue,
      if (isMinimal) texts.minimalVersion,
      if (challenge case (final done, final total))
        texts.challengeShort(done, total),
    ];
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final toggle = MergeSemantics(
      child: Semantics(
        checked: fulfilled,
        onTapHint: target == null || fulfilled ? null : texts.addOne,
        // Alternativa a mantener presionado (S-03).
        customSemanticsActions: {
          if (minimal != null)
            CustomSemanticsAction(label: texts.minimalVersion): onMinimal,
          if (target != null && amount > 0)
            CustomSemanticsAction(label: texts.subtractOne): () => onAdd(-1),
          if (target != null && !fulfilled)
            CustomSemanticsAction(label: texts.completeAll): onToggle,
        },
        child: InkWell(
          onTap: target == null
              ? onToggle
              // Ya cumplida, un toque de más no borra lo sumado.
              : fulfilled
              ? onAmount
              : () => onAdd(1),
          onLongPress: minimal == null ? null : onMinimal,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 4, 12),
            child: Row(
              children: [
                if (number case final number?)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, right: 2),
                    child: Text(
                      '$number',
                      style: theme.appBarTheme.titleTextStyle?.copyWith(
                        fontSize: 22,
                        color: colors.primary,
                      ),
                    ),
                  ),
                _Mark(
                  fulfilled: fulfilled,
                  minimal: isMinimal,
                  progress: target == null ? null : amount / target,
                  color: accent,
                  onColor: palette.onAccent,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: goal.goal.details.text,
                          children: [
                            if (goal.goal.details.important)
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: Icon(
                                    Icons.star_rounded,
                                    size: 20,
                                    color: accent,
                                    semanticLabel: texts.important,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        style: theme.textTheme.titleMedium,
                      ),
                      if (week != null) _Week(week, accent),
                      for (final detail in details)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(detail, style: secondary),
                        ),
                      // En rescate ya tiene su propio botón.
                      if (useMinimal &&
                          !fulfilled &&
                          !rescue &&
                          minimal != null)
                        ShortVersion(minimal),
                      if (streak != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Icon(
                                Icons.local_fire_department,
                                size: 16,
                                color: accent,
                              ),
                              const SizedBox(width: 4),
                              Expanded(child: Text(streak, style: secondary)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    // Con letra grande no cabe al lado del texto.
    final wide = MediaQuery.textScalerOf(context).scale(10) <= 12;
    // Con cantidad, la versión mínima está en su hoja.
    final offersMinimal =
        minimal != null && target == null && !fulfilled && !rescue;
    final actions = [
      if (onTimer case final onTimer?)
        IconButton(
          tooltip: clock == null
              ? texts.startTimerOf(goal.goal.details.text)
              : texts.seeTimerOf(goal.goal.details.text),
          icon: Icon(
            clock == null
                ? Icons.play_circle_outline_rounded
                : Icons.timer_outlined,
          ),
          color: colors.primary,
          onPressed: onTimer,
        ),
      if (target != null)
        IconButton(
          tooltip: texts.changeAmount(goal.goal.details.text),
          icon: const Icon(Icons.tune_rounded),
          color: colors.onSurfaceVariant,
          onPressed: onAmount,
        ),
      IconButton(
        tooltip: texts.seeGoal(goal.goal.details.text),
        icon: const Icon(Icons.chevron_right),
        color: colors.onSurfaceVariant,
        onPressed: onOpen,
      ),
    ];
    final row = Row(
      children: [
        Expanded(child: toggle),
        if (offersMinimal && wide)
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              textStyle: theme.textTheme.bodySmall?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                fontVariations: const [FontVariation.weight(800)],
              ),
            ),
            onPressed: onMinimal,
            child: Text(texts.minimalShort),
          ),
        // Con letra grande van uno sobre otro, para no quitarle sitio al texto.
        if (isLargeText(context)) Column(children: actions) else ...actions,
        const SizedBox(width: 4),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
      child: Card(
        child: _Fill(
          filled: fulfilled
              ? 1
              : target == null
              ? 0
              : min(1, amount / target),
          color: palette.tint(accent, colors.surfaceContainerLow),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              row,
              if (offersMinimal && !wide)
                TextButton(
                  onPressed: onMinimal,
                  child: Text(texts.minimalShort),
                ),
              if (quitting && !fulfilled)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primaryContainer,
                      foregroundColor: colors.onPrimaryContainer,
                    ),
                    onPressed: onToggle,
                    child: Text(
                      date == today
                          ? texts.achievedToday
                          : texts.achievedThatDay,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              if (offer != null)
                _Raise(goal.goal.details.measure!, offer, onAnswer: onRaise),
              if (rescue && minimal != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primaryContainer,
                      foregroundColor: colors.onPrimaryContainer,
                    ),
                    onPressed: onMinimal,
                    child: Text(
                      texts.tryMinimal(minimal),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «2 de 3 esta semana» (RF-27.2).
class _Week extends StatelessWidget {
  const _Week(this.week, this.color);

  final WeekProgress week;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final progress = texts.weekProgress(week.done, week.asked);
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          if (!week.isComplete) WeekDots(week, color: color),
          Text(
            week.isComplete ? texts.weekProgressExtra(progress) : progress,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// «¿Subimos a 15?». Nada cambia hasta que la persona responde.
class _Raise extends StatelessWidget {
  const _Raise(this.measure, this.value, {required this.onAnswer});

  final GoalMeasure measure;
  final int value;
  final void Function({required bool accepted}) onAnswer;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final later = TextButton(
      onPressed: () => onAnswer(accepted: false),
      child: Text(texts.notNow, textAlign: TextAlign.center),
    );
    final raise = FilledButton(
      onPressed: () => onAnswer(accepted: true),
      child: Text(texts.raiseTo(value), textAlign: TextAlign.center),
    );
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.trending_up_rounded, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${texts.raiseDone(texts.valueText(measure))} '
                  '${texts.raiseQuestion(value)}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
          if (isLargeText(context))
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [raise, later],
            )
          else
            Row(
              children: [
                Expanded(child: later),
                Expanded(child: raise),
              ],
            ),
        ],
      ),
    );
  }
}

/// Hoy conviene la versión corta (RF-23.6).
class ShortVersion extends StatelessWidget {
  const ShortVersion(this.minimal, {super.key});

  final String minimal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        AppLocalizations.of(context).shortToday(minimal),
        style: theme.textTheme.bodySmall?.copyWith(
          color: colors.onPrimaryContainer,
          fontWeight: FontWeight.w700,
          fontVariations: const [FontVariation.weight(700)],
        ),
      ),
    );
  }
}

/// El color de la meta llena la tarjeta de izquierda a derecha.
class _Fill extends StatelessWidget {
  const _Fill({required this.filled, required this.color, required this.child});

  /// De 0 a 1.
  final double filled;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(end: filled),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 400),
    curve: Curves.easeOutCubic,
    builder: (context, value, child) =>
        CustomPaint(painter: _FillPainter(value, color), child: child),
    // Las ondas del toque se ven sobre el color.
    child: Material(type: MaterialType.transparency, child: child),
  );
}

class _FillPainter extends CustomPainter {
  const _FillPainter(this.value, this.color);

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Offset.zero & Size(size.width * value, size.height),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_FillPainter old) =>
      old.value != value || old.color != color;
}

/// El círculo que se marca, o el anillo que se llena. Al cumplir salta y suelta
/// chispas.
class _Mark extends StatefulWidget {
  const _Mark({
    required this.fulfilled,
    required this.minimal,
    required this.color,
    required this.onColor,
    this.progress,
  });

  final bool fulfilled;
  final bool minimal;

  /// Parte de la cantidad ya sumada, o nulo si la meta se marca de una vez.
  final double? progress;
  final Color color;
  final Color onColor;

  @override
  State<_Mark> createState() => _MarkState();
}

class _MarkState extends State<_Mark> with SingleTickerProviderStateMixin {
  late final _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
    value: 1,
  );

  @override
  void didUpdateWidget(_Mark old) {
    super.didUpdateWidget(old);
    if (widget.fulfilled &&
        !old.fulfilled &&
        !MediaQuery.disableAnimationsOf(context)) {
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _pop,
    builder: (context, child) => CustomPaint(
      painter: _SparksPainter(_pop.value, widget.color),
      child: Transform.scale(
        // La marca se ve desde el primer cuadro (RF-04.2).
        scale: 0.6 + 0.4 * Curves.elasticOut.transform(_pop.value),
        child: child,
      ),
    ),
    child: SizedBox.square(
      dimension: 44,
      child: Center(
        child: SizedBox.square(
          dimension: 34,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.fulfilled ? widget.color : null,
              border: Border.all(
                color: widget.progress == null || widget.fulfilled
                    ? widget.color
                    : widget.color.withValues(alpha: 0.35),
                width: 3,
              ),
            ),
            child: widget.fulfilled
                ? Icon(
                    widget.minimal ? Icons.remove_rounded : Icons.check_rounded,
                    size: 24,
                    color: widget.onColor,
                  )
                : switch (widget.progress) {
                    final progress? => CustomPaint(
                      painter: _RingPainter(progress, widget.color),
                      child: Icon(
                        Icons.add_rounded,
                        size: 22,
                        color: widget.color,
                      ),
                    ),
                    null => null,
                  },
          ),
        ),
      ),
    ),
  );
}

/// La parte ya sumada, desde arriba y sobre el borde del círculo.
class _RingPainter extends CustomPainter {
  const _RingPainter(this.progress, this.color);

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawArc(
    (Offset.zero & size).deflate(1.5),
    -pi / 2,
    2 * pi * min(1, progress),
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = progress > 0 ? StrokeCap.round : StrokeCap.butt
      ..color = color,
  );

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}

class _SparksPainter extends CustomPainter {
  const _SparksPainter(this.value, this.color);

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (value == 1) return;
    final paint = Paint()
      ..color = color.withValues(alpha: 1 - value)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final center = size.center(Offset.zero);
    final near = 17 + 9 * value;
    for (var i = 0; i < 8; i++) {
      final way = Offset.fromDirection(i * pi / 4);
      canvas.drawLine(
        center + way * near,
        center + way * (near + 5 * (1 - value)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SparksPainter old) =>
      old.value != value || old.color != color;
}
