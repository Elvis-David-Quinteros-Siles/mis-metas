import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/theme.dart';

/// El comienzo de una pantalla: volver y Sol en su paisaje. Con [title], Sol va
/// a la derecha; sin él, grande y en el centro.
class SolHeader extends StatelessWidget {
  const SolHeader({
    required this.stage,
    required this.mood,
    this.title,
    this.subtitle,
    this.height = 212,
    super.key,
  });

  final int stage;
  final SolMood mood;
  final String? title;
  final String? subtitle;

  /// Sin contar la barra de estado. Con letra grande puede crecer.
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).extension<SkyColors>()!.stages[stage].text;
    return SolScene(
      stage: stage,
      mood: mood,
      place: title == null ? SolPlace.center : SolPlace.corner,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: double.infinity,
          minHeight: height + MediaQuery.paddingOf(context).top,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(4),
                child: BackButton(color: color),
              ),
              if (title case final title?)
                Padding(
                  // A la derecha va Sol; abajo, las montañas.
                  padding: const EdgeInsets.fromLTRB(20, 0, 140, 52),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SceneTitle(title, color: color),
                      if (subtitle case final subtitle?)
                        Text(
                          subtitle,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// El título de una pantalla con paisaje.
class SceneTitle extends StatelessWidget {
  const SceneTitle(this.text, {this.color, this.size = 28, super.key});

  final String text;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: Theme.of(context).appBarTheme.titleTextStyle?.copyWith(
        color: color,
        fontSize: size,
        height: (size * 1.2).round() / size,
      ),
    ),
  );
}
