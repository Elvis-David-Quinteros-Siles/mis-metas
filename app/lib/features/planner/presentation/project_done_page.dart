import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/goals/presentation/areas_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';

/// La fiesta al terminar una meta grande (RF-30.5).
class ProjectDonePage extends StatefulWidget {
  const ProjectDonePage(this.id, {super.key});

  final String id;

  @override
  State<ProjectDonePage> createState() => _ProjectDonePageState();
}

class _ProjectDonePageState extends State<ProjectDonePage> {
  SolMood _mood = SolMood.happy;

  @override
  void initState() {
    super.initState();
    // El confeti cae cuando Sol cambia de ánimo.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _mood = SolMood.party);
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tracked = switch (context.watch<PlannerCubit>().state) {
      final PlannerReady state => state.project(widget.id),
      PlannerLoading() || PlannerError() => null,
    };
    final area = context
        .watch<AreasCubit>()
        .state
        .areas
        .where((a) => a.id == tracked?.project.areaId)
        .firstOrNull;
    // Entero: con medio píxel se ve una línea bajo el paisaje.
    final height = min(
      450,
      MediaQuery.sizeOf(context).height * 0.56,
    ).floorToDouble();
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SolScene(
                  stage: 5,
                  mood: _mood,
                  child: CustomPaint(
                    size: Size.fromHeight(height),
                    painter: _Flag(
                      color: projectColor(context, area),
                      pole: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                  child: Column(
                    children: [
                      Semantics(
                        header: true,
                        liveRegion: true,
                        child: Text(
                          texts.youDidIt,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      if (tracked != null) ...[
                        Text(
                          tracked.project.name,
                          textAlign: TextAlign.center,
                          style: bold(theme.textTheme.bodyMedium),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          texts.youDidItHelp(tracked.steps.length),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Spacer(),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    child: FilledButton(
                      onPressed: () => context.pop(),
                      child: Text(texts.keepGoing),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// La bandera en el cerro de la izquierda, sin tapar a Sol.
class _Flag extends CustomPainter {
  const _Flag({required this.color, required this.pole});

  final Color color;
  final Color pole;

  @override
  void paint(Canvas canvas, Size size) {
    // Las mismas medidas que el paisaje de [SolScene] en el centro.
    final hills = min(size.width, size.height) * 0.2 * 1.45;
    final base = Offset(size.width * 0.1, size.height - hills * 0.68);
    final top = base.translate(0, -54);
    canvas
      ..drawLine(
        base,
        top,
        Paint()
          ..color = pole
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      )
      ..drawPath(
        Path()
          ..moveTo(top.dx + 2, top.dy)
          ..relativeLineTo(40, 0)
          ..relativeLineTo(-10, 13)
          ..relativeLineTo(10, 13)
          ..relativeLineTo(-40, 0)
          ..close(),
        Paint()..color = color,
      );
  }

  @override
  bool shouldRepaint(_Flag old) => old.color != color || old.pole != pole;
}
