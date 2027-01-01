import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/area_look.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/planner/domain/planner_repository.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';

/// Lo que dice un fallo sin un campo propio.
void showPlannerFailure(BuildContext context, PlannerFailure failure) =>
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(switch (failure) {
            PlannerFailure.tooManySteps => AppLocalizations.of(
              context,
            ).stepsFull,
            PlannerFailure.textRequired ||
            PlannerFailure.textTooLong ||
            PlannerFailure.whyTooLong ||
            PlannerFailure.stepRequired ||
            PlannerFailure.stepsLeft ||
            PlannerFailure.tooManyChosen ||
            PlannerFailure.storage => AppLocalizations.of(context).notSaved,
          }),
        ),
      );

/// Verdadero si se guardó. Si no, lo dice.
Future<bool> savedOrTold(
  BuildContext context,
  Future<PlannerResult> change,
) async {
  final result = await change;
  if (result case Err(:final failure)) {
    if (context.mounted) showPlannerFailure(context, failure);
    return false;
  }
  return true;
}

/// El color de una meta grande: el de su área, o el de la app.
Color projectColor(BuildContext context, Area? area) => area == null
    ? Theme.of(context).colorScheme.primary
    : areaColor(context, area.style);

Color onProjectColor(BuildContext context) =>
    Theme.of(context).extension<AreaColors>()!.onArea;

TextStyle? bold(TextStyle? style) => style?.copyWith(
  fontWeight: FontWeight.w700,
  fontVariations: const [FontVariation.weight(700)],
);

/// El fondo dorado de una fecha especial.
Color celebrationTint(BuildContext context) {
  final theme = Theme.of(context);
  return Color.alphaBlend(
    const Color(0xFFFFC83D)
        .withValues(alpha: theme.brightness == Brightness.light ? 0.3 : 0.2),
    theme.colorScheme.surfaceContainerLow,
  );
}

extension PlannerTexts on AppLocalizations {
  /// «Hoy», «En 43 días» o «Fue el 3 de marzo».
  String whenIs(LocalDate date, LocalDate today) => date < today
      ? dateWasOn(longDate(date, today))
      : inDays(today.daysUntil(date));
}

/// Texto secundario, un poco más grande que el pequeño de la app.
TextStyle? soft(BuildContext context) {
  final theme = Theme.of(context);
  return theme.textTheme.bodySmall?.copyWith(
    color: theme.colorScheme.onSurfaceVariant,
    fontSize: 14,
    height: 20 / 14,
  );
}

/// El título de un grupo, con su ícono.
class GroupTitle extends StatelessWidget {
  const GroupTitle(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      header: true,
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              style: bold(theme.textTheme.bodyMedium)?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cuánto va. Lo dice también un texto al lado.
class ProgressLine extends StatelessWidget {
  const ProgressLine({
    required this.value,
    required this.color,
    required this.track,
    this.height = 8,
    super.key,
  });

  final double value;
  final Color color;
  final Color track;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: TweenAnimationBuilder(
      tween: Tween(end: value),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 300),
      builder: (context, value, _) => LinearProgressIndicator(
        value: value,
        minHeight: height,
        color: color,
        backgroundColor: track,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    ),
  );
}

/// Lo que se hace una sola vez se marca con un cuadrado; una meta, con un
/// círculo.
class SquareCheck extends StatelessWidget {
  const SquareCheck({
    required this.text,
    required this.isDone,
    required this.color,
    required this.onTap,
    super.key,
  });

  final String text;
  final bool isDone;
  final Color color;

  /// Nulo si solo se lee.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      checked: isDone,
      child: IconButton(
        tooltip: AppLocalizations.of(context).markItem(text),
        onPressed: onTap,
        icon: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: isDone ? color : theme.colorScheme.surfaceContainerLow,
            border: Border.all(color: color, width: 2),
            borderRadius: BorderRadius.circular(9),
          ),
          child: isDone
              ? Icon(Icons.check, size: 20, color: onProjectColor(context))
              : null,
        ),
      ),
    );
  }
}

/// Un punto del camino, unido al anterior y al siguiente.
class PathRow extends StatelessWidget {
  const PathRow({
    required this.node,
    required this.child,
    this.isFirst = false,
    this.isLast = false,
    super.key,
  });

  /// De [nodeSize] de lado.
  final Widget node;
  final Widget child;
  final bool isFirst;
  final bool isLast;

  static const nodeSize = 48.0;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      if (!isFirst || !isLast)
        Positioned(
          left: nodeSize / 2 - 1.5,
          width: 3,
          top: isFirst ? nodeSize / 2 : 0,
          bottom: isLast ? null : 0,
          height: isLast ? nodeSize / 2 : null,
          child: ColoredBox(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox.square(
            dimension: nodeSize,
            child: Center(child: node),
          ),
          const SizedBox(width: 6),
          Expanded(child: child),
        ],
      ),
    ],
  );
}

/// El círculo de un punto del camino.
class PathNode extends StatelessWidget {
  const PathNode({
    required this.color,
    this.child,
    this.border,
    this.size = 36,
    super.key,
  });

  final Color color;
  final Color? border;
  final double size;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: border == null ? null : Border.all(color: border!, width: 4),
    ),
    // El número no cabe si crece con la letra.
    child: child == null ? null : MediaQuery.withNoTextScaling(child: child!),
  );
}
