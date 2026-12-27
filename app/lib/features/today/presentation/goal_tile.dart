import 'dart:math';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

/// Una meta del día. Un toque la marca o la desmarca.
class GoalTile extends StatelessWidget {
  const GoalTile({
    required this.goal,
    required this.order,
    required this.date,
    required this.today,
    required this.onToggle,
    required this.onMinimal,
    required this.onOpen,
    this.challenge,
    super.key,
  });

  final TrackedGoal goal;

  /// Su lugar entre todas las metas, que decide el color (S-48).
  final int order;
  final LocalDate date;
  final LocalDate today;

  /// Días cumplidos y total de su reto (RF-19.3).
  final (int, int)? challenge;
  final VoidCallback onToggle;
  final VoidCallback onMinimal;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final palette = theme.extension<GoalColors>()!;
    final accent = palette.accent(max(0, order));
    final fulfilled = goal.isFulfilledOn(date);
    final isMinimal = goal.statusOn(date) == CheckInStatus.minimal;
    final streak = goal.streak(today);
    final minimal = goal.goal.details.minimalVersion;
    final rescue = date == today && goal.needsRescue(today);
    final details = [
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
        // Alternativa a mantener presionado (S-03).
        customSemanticsActions: {
          if (minimal != null)
            CustomSemanticsAction(label: texts.minimalVersion): onMinimal,
        },
        child: InkWell(
          onTap: onToggle,
          onLongPress: minimal == null ? null : onMinimal,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 4, 12),
            child: Row(
              children: [
                _Mark(
                  fulfilled: fulfilled,
                  minimal: isMinimal,
                  color: accent,
                  onColor: palette.onAccent,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.goal.details.text,
                        style: theme.textTheme.titleMedium,
                      ),
                      for (final detail in details)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(detail, style: secondary),
                        ),
                      if (streak > 1)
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
                              Expanded(
                                child: Text(
                                  texts.streak(streak),
                                  style: secondary,
                                ),
                              ),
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
    final offersMinimal = minimal != null && !fulfilled && !rescue;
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
        IconButton(
          tooltip: texts.seeGoal(goal.goal.details.text),
          icon: const Icon(Icons.chevron_right),
          color: colors.onSurfaceVariant,
          onPressed: onOpen,
        ),
        const SizedBox(width: 4),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
      child: Card(
        child: _Fill(
          filled: fulfilled,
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

/// El color de la meta llena la tarjeta de izquierda a derecha.
class _Fill extends StatelessWidget {
  const _Fill({required this.filled, required this.color, required this.child});

  final bool filled;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(end: filled ? 1 : 0),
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

/// El círculo que se marca. Al cumplir salta y suelta chispas.
class _Mark extends StatefulWidget {
  const _Mark({
    required this.fulfilled,
    required this.minimal,
    required this.color,
    required this.onColor,
  });

  final bool fulfilled;
  final bool minimal;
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
              border: Border.all(color: widget.color, width: 3),
            ),
            child: widget.fulfilled
                ? Icon(
                    widget.minimal ? Icons.remove_rounded : Icons.check_rounded,
                    size: 24,
                    color: widget.onColor,
                  )
                : null,
          ),
        ),
      ),
    ),
  );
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
