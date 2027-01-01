import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/journal/domain/win.dart';
import 'package:mismetas/features/journal/presentation/envelope.dart';
import 'package:mismetas/features/month/domain/year_summary.dart';
import 'package:mismetas/features/month/presentation/look_back.dart';
import 'package:mismetas/features/month/presentation/year_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';

/// Cómo fue un año: solo lo que pasó, nunca lo que faltó (RF-34.5).
class YearPage extends StatelessWidget {
  const YearPage({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const _Header(),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
              child: switch (context.watch<YearCubit>().state) {
                YearLoading() => const SizedBox.shrink(),
                YearError() => Text(texts.loadFailed),
                YearReady(:final summary) => _Summary(summary),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatefulWidget {
  const _Header();

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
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
    final sky = theme.extension<SkyColors>()!.stages.last;
    final cubit = context.read<YearCubit>();
    return ColoredBox(
      color: sky.sky,
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Stack(
              children: [
                // Ya es muy grande: más, taparía el botón.
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(56, 14, 56, 0),
                    child: MergeSemantics(
                      child: Semantics(
                        header: true,
                        child: SizedBox(
                          width: double.infinity,
                          child: Column(
                            children: [
                              Text(
                                cubit.isOver
                                    ? texts.yearWasYour
                                    : texts.yearGoesYour,
                                style: bold(theme.textTheme.bodyMedium)
                                    ?.copyWith(color: sky.text),
                              ),
                              Text(
                                '${cubit.year}',
                                style: theme.appBarTheme.titleTextStyle
                                    ?.copyWith(
                                      color: sky.text,
                                      fontSize: 72,
                                      height: 1,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: BackButton(color: sky.text),
                ),
              ],
            ),
          ),
          MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: SolScene(
              stage: 5,
              mood: _mood,
              child: const SizedBox(height: 232, width: double.infinity),
            ),
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.summary);

  final YearSummary summary;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final YearSummary(
      :fulfilled,
      :sunny,
      :achievements,
      :finishedProjects,
      :streak,
      :achieved,
    ) = summary;
    // Lo que está en cero no se muestra (S-89).
    final figures = [
      if (fulfilled > 0)
        Figure(
          Icons.check_rounded,
          fulfilled,
          texts.reviewFulfilled(fulfilled),
          color: colors.primaryContainer,
        ),
      if (sunny > 0)
        Figure(
          Icons.wb_sunny_outlined,
          sunny,
          texts.reviewSunny(sunny),
          color: celebrationTint(context),
        ),
      if (achievements > 0)
        Figure(
          Icons.emoji_events_outlined,
          achievements,
          texts.yearAchievements(achievements),
          color: celebrationTint(context),
        ),
      if (finishedProjects > 0)
        Figure(
          Icons.flag_outlined,
          finishedProjects,
          texts.yearProjects(finishedProjects),
          color: colors.primaryContainer,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (summary.isEmpty)
          Text(
            context.read<YearCubit>().isOver
                ? texts.yearWasEmpty
                : texts.yearEmpty,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        for (var i = 0; i < figures.length; i += 2)
          Figures(figures.skip(i).take(2).toList()),
        if (streak != null) _Streak(streak),
        if (achieved.isNotEmpty)
          TitledCard(
            texts.winsTab,
            child: Column(
              children: [
                for (final (index, item) in achieved.indexed) ...[
                  if (index > 0) const Divider(height: 1),
                  _AchievedLine(item),
                ],
              ],
            ),
          ),
        EntryCard(
          leading: const Envelope(size: 64),
          title: texts.writeToFuture,
          help: texts.writeToFutureHelp,
          onTap: () => unawaited(context.push(Routes.writeLetter)),
        ),
      ],
    );
  }
}

class _Streak extends StatelessWidget {
  const _Streak(this.streak);

  final YearStreak streak;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final night = theme.extension<SkyColors>()!.stages.first;
    final body = theme.textTheme.bodyMedium?.copyWith(color: night.text);
    return MergeSemantics(
      child: Material(
        color: night.sky,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                texts.yourBestStreak,
                style: soft(context)?.copyWith(color: night.text),
              ),
              Text(
                streak.inWeeks
                    ? texts.weeksStreak(streak.length)
                    : texts.streak(streak.length),
                style: theme.appBarTheme.titleTextStyle?.copyWith(
                  color: night.text,
                  fontSize: 30,
                  height: 38 / 30,
                ),
              ),
              Text(streak.goal.details.text, style: bold(body)),
            ],
          ),
        ),
      ),
    );
  }
}

class _AchievedLine extends StatelessWidget {
  const _AchievedLine(this.item);

  final Achieved item;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat.MMMMd(AppLocalizations.of(context).localeName);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            Icon(
              item.project == null
                  ? Icons.emoji_events_outlined
                  : Icons.flag_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.text,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(date.format(item.date.midnight), style: soft(context)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
