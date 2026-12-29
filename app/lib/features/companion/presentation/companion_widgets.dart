import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';

/// Solo Sol, sin paisaje.
class SolAlone extends StatelessWidget {
  const SolAlone(this.size, {this.mood = SolMood.greeting, super.key});

  final double size;
  final SolMood mood;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SolScene(
      stage: 5,
      mood: mood,
      place: SolPlace.alone,
      child: SizedBox.square(dimension: size),
    ),
  );
}

/// Cuántas consultas quedan hoy (RF-23.7). Nada si todavía no se sabe.
class QueriesLeft extends StatelessWidget {
  const QueriesLeft(this.left, {super.key});

  final int? left;

  @override
  Widget build(BuildContext context) => switch (left) {
    null => const SizedBox.shrink(),
    final left => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        AppLocalizations.of(context).queriesLeft(left),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    ),
  };
}

/// Una pantalla con el contenido arriba y la acción fija abajo.
class CompanionScaffold extends StatelessWidget {
  const CompanionScaffold({
    required this.title,
    required this.children,
    this.actions = const [],
    super.key,
  });

  final String title;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: SceneTitle(title, size: 25)),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: actions,
            ),
          ),
        ],
      ),
    ),
  );
}
