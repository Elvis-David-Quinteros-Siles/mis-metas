import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/option_switch.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_filter.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/area_look.dart';
import 'package:mismetas/features/goals/presentation/goal_list_cubit.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/planner/presentation/plans_view.dart';

enum _Filter { area, dayPart, status }

class GoalListPage extends StatefulWidget {
  const GoalListPage({super.key});

  @override
  State<GoalListPage> createState() => _GoalListPageState();
}

class _GoalListPageState extends State<GoalListPage> {
  final _query = TextEditingController();
  _Filter? _open;
  bool _showsPlans = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _apply(GoalFilter filter) {
    setState(() => _open = null);
    context.read<GoalListCubit>().filter(filter);
  }

  void _clear() {
    _query.clear();
    _apply(const GoalFilter());
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(texts.goalListTitle)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
            child: OptionSwitch(
              options: {false: texts.goalsTab, true: texts.plansTab},
              selected: _showsPlans,
              onSelected: (plans) {
                FocusScope.of(context).unfocus();
                setState(() => _showsPlans = plans);
              },
            ),
          ),
          Expanded(child: _showsPlans ? const PlansView() : _goals(texts)),
        ],
      ),
    );
  }

  Widget _goals(AppLocalizations texts) =>
      BlocBuilder<GoalListCubit, GoalListState>(
        builder: (context, state) => switch (state) {
          GoalListLoading() => const SizedBox.shrink(),
          GoalListError() => _Message(texts.loadFailed),
          GoalListReady(hasGoals: false) => _Message(texts.goalListEmpty),
          GoalListReady() => CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
                sliver: SliverToBoxAdapter(child: _search(texts, state)),
              ),
              if (state.goals.isEmpty)
                SliverToBoxAdapter(child: _Message(texts.noGoalsFound)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                sliver: SliverList.separated(
                  itemCount: state.goals.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) => _GoalRow(
                    state.goals[index],
                    area: state.areaOf(state.goals[index]),
                    today: state.today,
                  ),
                ),
              ),
            ],
          ),
        },
      );

  Widget _search(AppLocalizations texts, GoalListReady state) {
    final filter = state.filter;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _query,
          textInputAction: TextInputAction.search,
          onChanged: (query) => context.read<GoalListCubit>().filter(
            filter.copyWith(query: query),
          ),
          decoration: InputDecoration(
            labelText: texts.searchGoal,
            floatingLabelBehavior: FloatingLabelBehavior.never,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: filter.query.isEmpty
                ? null
                : IconButton(
                    tooltip: texts.clearSearch,
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _query.clear();
                      _apply(filter.copyWith(query: ''));
                    },
                  ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final kind in _Filter.values)
              PillChoice(
                _label(texts, state, kind),
                isSelected: _isOn(filter, kind),
                trailing: _open == kind ? Icons.expand_less : Icons.expand_more,
                onTap: () =>
                    setState(() => _open = _open == kind ? null : kind),
              ),
          ],
        ),
        if (_open case final kind?) ...[
          const SizedBox(height: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _options(texts, state, kind),
              ),
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              runAlignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    texts.goalCount(state.goals.length),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                if (!filter.isEmpty)
                  TextButton(
                    onPressed: _clear,
                    child: Text(texts.clearFilters),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  bool _isOn(GoalFilter filter, _Filter kind) => switch (kind) {
    _Filter.area => filter.areaId != null,
    _Filter.dayPart => filter.dayPart != null,
    _Filter.status => filter.paused != null,
  };

  /// Lo elegido, o el nombre del filtro.
  String _label(AppLocalizations texts, GoalListReady state, _Filter kind) {
    final filter = state.filter;
    return switch (kind) {
      _Filter.area => switch (filter.areaId) {
        null => texts.filterArea,
        GoalFilter.noArea => texts.noArea,
        final id => texts.areaName(state.areas.firstWhere((a) => a.id == id)),
      },
      _Filter.dayPart => switch (filter.dayPart) {
        null => texts.filterDayPart,
        final part => texts.dayPart(part),
      },
      _Filter.status => switch (filter.paused) {
        null => texts.filterStatus,
        true => texts.pausedGoals,
        false => texts.activeGoals,
      },
    };
  }

  /// Tocar la que ya está elegida la quita.
  List<Widget> _options(
    AppLocalizations texts,
    GoalListReady state,
    _Filter kind,
  ) {
    final filter = state.filter;
    return switch (kind) {
      _Filter.area => [
        for (final area in state.areas)
          PillChoice(
            texts.areaName(area),
            leading: areaIcon(area.style),
            leadingColor: areaColor(context, area.style),
            isSelected: filter.areaId == area.id,
            onTap: () => _apply(
              filter.copyWith(
                areaId: () => filter.areaId == area.id ? null : area.id,
              ),
            ),
          ),
        PillChoice(
          texts.noArea,
          isSelected: filter.areaId == GoalFilter.noArea,
          onTap: () => _apply(
            filter.copyWith(
              areaId: () => filter.areaId == null ? GoalFilter.noArea : null,
            ),
          ),
        ),
      ],
      _Filter.dayPart => [
        for (final part in DayPart.values)
          PillChoice(
            texts.dayPart(part),
            isSelected: filter.dayPart == part,
            onTap: () => _apply(
              filter.copyWith(
                dayPart: () => filter.dayPart == part ? null : part,
              ),
            ),
          ),
      ],
      _Filter.status => [
        for (final paused in [false, true])
          PillChoice(
            paused ? texts.pausedGoals : texts.activeGoals,
            isSelected: filter.paused == paused,
            onTap: () => _apply(
              filter.copyWith(
                paused: () => filter.paused == paused ? null : paused,
              ),
            ),
          ),
      ],
    };
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

class _GoalRow extends StatelessWidget {
  const _GoalRow(this.goal, {required this.area, required this.today});

  final Goal goal;
  final Area? area;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final pause = goal.pauseAt(today);
    return Card(
      child: InkWell(
        onTap: () => unawaited(context.push(Routes.goal(goal.id))),
        child: Semantics(
          button: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
            child: Row(
              children: [
                Semantics(
                  label: area == null ? null : texts.areaName(area!),
                  child: AreaBadge(area?.style),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.details.text,
                        style: theme.textTheme.titleMedium,
                      ),
                      Row(
                        children: [
                          if (pause != null)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Icon(Icons.pause, size: 16, color: muted),
                            ),
                          Flexible(
                            child: Text(
                              pause == null
                                  ? '${texts.dayPart(goal.details.dayPart)} · '
                                        '${texts.rhythmText(goal.rhythmOn(today))}'
                                  : texts.pauseText(pause, today),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
