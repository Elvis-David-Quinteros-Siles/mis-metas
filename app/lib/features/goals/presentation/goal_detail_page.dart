import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/presentation/goal_actions.dart';
import 'package:mismetas/features/goals/presentation/goal_detail_cubit.dart';
import 'package:mismetas/features/goals/presentation/goal_photo.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';

/// Al tocar «Borrar» se cierra con `true`: Hoy borra y ofrece «Deshacer».
class GoalDetailPage extends StatelessWidget {
  const GoalDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return BlocConsumer<GoalDetailCubit, GoalDetailState>(
      listener: (context, state) {
        if (state is GoalDetailGone && context.canPop()) context.pop();
      },
      builder: (context, state) => switch (state) {
        GoalDetailLoading() || GoalDetailGone() => const Scaffold(),
        GoalDetailReady(:final goal, :final today) => Scaffold(
          body: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              _Climb(goal: goal, today: today),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: _About(goal),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: GoalActions(goal: goal, today: today),
              ),
              const SizedBox(height: 24),
              Center(
                child: TextButton(
                  onPressed: () => context.pop(true),
                  child: Text(texts.deleteGoal),
                ),
              ),
            ],
          ),
        ),
      },
    );
  }
}

/// Los últimos 30 días como un sendero que sube hacia Sol (S-57).
class _Climb extends StatelessWidget {
  const _Climb({required this.goal, required this.today});

  static const _days = 30;
  static const _stage = 1;

  final TrackedGoal goal;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sky = theme.extension<SkyColors>()!.stages[_stage];
    final isLarge = isLargeText(context);
    final streak = goal.streak(today);
    final first = today.addDays(1 - _days);
    final dates = [for (var i = 0; i < _days; i++) first.addDays(i)];
    final hasHistory = goal.statuses.values.any((s) => s.isFulfilled);
    final caption = theme.textTheme.bodySmall?.copyWith(
      color: sky.text,
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w700,
      fontVariations: const [FontVariation.weight(700)],
    );
    return SolScene(
      stage: _stage,
      mood: streak > 0 ? SolMood.happy : SolMood.greeting,
      place: SolPlace.summit,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  BackButton(color: sky.text),
                  IconButton(
                    tooltip: texts.edit,
                    icon: const Icon(Icons.edit_outlined),
                    color: sky.text,
                    onPressed: () =>
                        context.push(Routes.editGoal(goal.goal.id)),
                  ),
                ],
              ),
            ),
            Padding(
              // Sol va a la derecha; con letra grande, debajo del texto.
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                isLarge ? 20 : 124,
                isLarge ? 72 : 0,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 76),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SceneTitle(goal.goal.details.text, color: sky.text),
                    if (streak > 0) _Streak(streak, sky.text),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: SolScene.slope,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Semantics(
                      container: true,
                      label: texts.fulfilledDays(
                        dates.where(goal.isFulfilledOn).length,
                      ),
                      child: CustomPaint(
                        painter: _TrailPainter([
                          for (final date in dates)
                            goal.isDueOn(date) || goal.isFulfilledOn(date)
                                ? goal.statusOn(date)
                                : null,
                        ], sky: sky),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 34,
                    child: hasHistory
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(texts.last30Days, style: caption),
                              ),
                              Text(texts.todayTitle, style: caption),
                            ],
                          )
                        : Text(texts.noHistory, style: caption),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «15 días seguidos», con el número en grande.
class _Streak extends StatelessWidget {
  const _Streak(this.days, this.color);

  final int days;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = AppLocalizations.of(context).streak(days);
    final rest = text.substring('$days'.length);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$days',
            style: theme.textTheme.titleLarge?.copyWith(
              color: color,
              fontSize: 48,
              height: 58 / 48,
            ),
          ),
          TextSpan(
            text: rest,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              fontVariations: const [FontVariation.weight(800)],
            ),
          ),
        ],
      ),
    );
  }
}

/// Un punto por día. Un día sin tocar es nulo. Lo que no se cumplió se ve
/// neutro (S-07).
class _TrailPainter extends CustomPainter {
  const _TrailPainter(this.days, {required this.sky});

  final List<CheckInStatus?> days;
  final SkyStage sky;

  static const _sun = Color(0xFFFFC83D);

  @override
  void paint(Canvas canvas, Size size) {
    // Termina a los pies de Sol.
    final width = size.width - 24 - 78;
    Offset at(int i) {
      final t = i / (days.length - 1);
      return Offset(
        24 + width * t,
        size.height * (0.52 - 0.38 * t) + 7 * sin(3 * pi * t),
      );
    }

    final trail = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < days.length; i++) {
      trail.lineTo(at(i).dx, at(i).dy);
    }
    final soft = Paint()
      ..color = sky.text.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(trail, soft);
    for (final (i, status) in days.indexed) {
      final place = at(i);
      switch (status) {
        case CheckInStatus.done:
          canvas.drawCircle(place, 4.6, Paint()..color = _sun);
        case CheckInStatus.minimal:
          canvas
            ..drawCircle(place, 5.4, Paint()..color = sky.text)
            ..drawCircle(place, 3.2, Paint()..color = _sun);
        case CheckInStatus.none:
          canvas
            ..drawCircle(place, 2.9, Paint()..color = sky.sky)
            ..drawCircle(place, 2.9, soft);
        case null:
          canvas.drawCircle(place, 1.8, Paint()..color = sky.text);
      }
    }
  }

  @override
  bool shouldRepaint(_TrailPainter old) =>
      old.sky != sky || !listEquals(old.days, days);
}

class _About extends StatelessWidget {
  const _About(this.goal);

  final TrackedGoal goal;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final details = goal.goal.details;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (details.why case final why?) ...[
          SceneTitle(texts.quoted(why), size: 22),
          const SizedBox(height: 12),
        ],
        if (details.photoId case final id?) ...[
          GoalPhoto(id, label: texts.photoOf(details.text)),
          const SizedBox(height: 12),
        ],
        for (final (icon, label, value) in [
          (Icons.link, texts.goalRoutine, details.cue),
          (Icons.bolt_outlined, texts.onHardDays, details.minimalVersion),
          (
            Icons.event_outlined,
            texts.yourDays,
            '${texts.daysSummary(goal.goal.schedules.last.days)}'
                ' · ${texts.dayPart(details.dayPart)}',
          ),
        ])
          if (value != null) _Fact(icon: icon, label: label, value: value),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: colors.primaryContainer,
            child: Icon(icon, color: colors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontSize: 14,
                    height: 20 / 14,
                  ),
                ),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontVariations: const [FontVariation.weight(800)],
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
