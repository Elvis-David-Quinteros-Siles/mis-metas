import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/coach/presentation/coach_bloc.dart';
import 'package:mismetas/features/coach/presentation/coach_widgets.dart';
import 'package:mismetas/features/coach/presentation/templates.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/presentation/day_part_picker.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';

/// Tres preguntas y, al final, metas para elegir (RF-02, RF-09).
class IdeasPage extends StatefulWidget {
  const IdeasPage({super.key});

  @override
  State<IdeasPage> createState() => _IdeasPageState();
}

class _IdeasPageState extends State<IdeasPage> {
  static const _questions = 3;

  final _wish = TextEditingController();
  final _why = TextEditingController();
  DayPart _part = DayPart.anytime;
  int _step = 0;
  bool _wishMissing = false;

  @override
  void dispose() {
    _wish.dispose();
    _why.dispose();
    super.dispose();
  }

  void _next() {
    if (_wish.text.trim().isEmpty) {
      setState(() => _wishMissing = true);
      return;
    }
    if (_step < _questions - 1) {
      setState(() => _step++);
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<CoachBloc>().add(
      IdeasRequested(
        Wish(
          text: _wish.text.trim(),
          why: _why.text.trim(),
          availableAt: _part,
        ),
        templates: AppLocalizations.of(context).templates(_part),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return BlocConsumer<CoachBloc, CoachState>(
      listenWhen: (_, state) => state is CoachReady && state.notSaved,
      listener: (context, _) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(texts.notSaved))),
      builder: (context, state) => PopScope(
        canPop: state is! CoachAsking || _step == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _step--);
        },
        child: Scaffold(
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                _Scene(
                  state,
                  step: _step,
                  // Se encoge con el teclado, pero no se va.
                  share: state is CoachAsking ? 0.34 : 0.24,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: switch (state) {
                        CoachAsking() => _question(texts),
                        CoachThinking() => const CoachWaiting(),
                        final CoachReady ready => _Proposals(ready),
                        CoachSupported(:final message) => CoachMessage(message),
                        CoachFailed(:final failure) => CoachFailureMessage(
                          failure,
                        ),
                      },
                    ),
                  ),
                ),
                if (_action(context, texts, state) case final action?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                    child: SizedBox(width: double.infinity, child: action),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget? _action(
    BuildContext context,
    AppLocalizations texts,
    CoachState state,
  ) => switch (state) {
    CoachAsking() => FilledButton(
      onPressed: _next,
      child: Text(_step < _questions - 1 ? texts.next : texts.seeIdeas),
    ),
    CoachThinking() => null,
    CoachReady(:final proposals) when proposals.any((p) => p.added) => _done(
      context,
      texts,
    ),
    CoachFailed() ||
    CoachReady(proposals: []) ||
    CoachReady(failure: _?) => FilledButton(
      onPressed: () => context.pushReplacement(Routes.newGoal),
      child: Text(texts.writeMyGoal),
    ),
    CoachReady() || CoachSupported() => _done(context, texts),
  };

  Widget _done(BuildContext context, AppLocalizations texts) =>
      FilledButton(onPressed: () => context.pop(), child: Text(texts.done));

  Widget _question(AppLocalizations texts) {
    final theme = Theme.of(context);
    final title = [texts.askWish, texts.goalWhy, texts.askMoment][_step];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < _questions; i++)
                Expanded(
                  flex: i == _step ? 3 : 1,
                  child: Container(
                    height: 8,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: i <= _step
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          texts.progress(_step + 1, _questions),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Semantics(header: true, liveRegion: true, child: SceneTitle(title)),
        const SizedBox(height: 16),
        switch (_step) {
          0 => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _answer(
                _wish,
                title,
                texts.askWishHelp,
                error: _wishMissing ? texts.wishRequired : null,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final example in [
                    texts.wishRead,
                    texts.wishMove,
                    texts.wishSleep,
                    texts.wishSave,
                  ])
                    ActionChip(
                      label: Text(example),
                      onPressed: () => setState(() {
                        _wish.text = example;
                        _wishMissing = false;
                      }),
                    ),
                ],
              ),
            ],
          ),
          1 => _answer(_why, title, texts.canBeEmpty),
          _ => DayPartPicker(
            selected: _part,
            onSelected: (part) => setState(() => _part = part),
          ),
        },
      ],
    );
  }

  Widget _answer(
    TextEditingController controller,
    String question,
    String help, {
    String? error,
  }) => Semantics(
    label: question,
    child: TextField(
      key: ValueKey(controller),
      controller: controller,
      // En la primera, el teclado taparía los ejemplos.
      autofocus: _step > 0,
      maxLength: Wish.maxLength,
      maxLines: null,
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.next,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (_) {
        if (_wishMissing) setState(() => _wishMissing = false);
      },
      onSubmitted: (_) => _next(),
      decoration: InputDecoration(
        helperText: help,
        helperMaxLines: 3,
        errorText: error,
        errorMaxLines: 3,
      ),
    ),
  );
}

class _Scene extends StatelessWidget {
  const _Scene(this.state, {required this.step, required this.share});

  final CoachState state;
  final int step;

  /// Qué parte del alto libre ocupa.
  final double share;

  @override
  Widget build(BuildContext context) {
    final stage = state is CoachAsking ? 3 + step : 5;
    final color = Theme.of(context).extension<SkyColors>()!.stages[stage].text;
    final media = MediaQuery.of(context);
    final free = media.size.height - media.viewInsets.bottom;
    return SolScene(
      stage: stage,
      mood: coachMood(state),
      child: AnimatedContainer(
        duration: media.disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 300),
        // Entero: si no, se ve una línea entre las dos partes.
        height: max(free * share, media.padding.top + 100).floorToDouble(),
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  BackButton(color: color),
                  if (state is CoachAsking || state is CoachThinking)
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: color),
                      onPressed: () => context.pop(),
                      child: Text(AppLocalizations.of(context).skip),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Proposals extends StatelessWidget {
  const _Proposals(this.ready);

  final CoachReady ready;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final CoachReady(:proposals, :failure) = ready;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (failure != null) ...[
          CoachFailureMessage(failure),
          const SizedBox(height: 16),
        ],
        SceneTitle(texts.ideasTitle),
        const SizedBox(height: 4),
        Semantics(
          liveRegion: true,
          child: Text(
            proposals.isEmpty
                ? texts.noMoreIdeas
                : failure == null
                ? texts.chooseIdeas
                : texts.chooseTemplates,
          ),
        ),
        for (final proposal in proposals)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: _ProposalCard(proposal, key: ValueKey(proposal.id)),
          ),
      ],
    );
  }
}

class _ProposalCard extends StatelessWidget {
  const _ProposalCard(this.proposal, {super.key});

  final Proposal proposal;

  Future<void> _edit(BuildContext context) async {
    final bloc = context.read<CoachBloc>();
    final saved = await context.push<bool>(
      Routes.newGoal,
      extra: proposal.draft,
    );
    if ((saved ?? false) && !bloc.isClosed) {
      bloc.add(ProposalEdited(proposal.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bloc = context.read<CoachBloc>();
    final draft = proposal.draft;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(draft.text, style: theme.textTheme.titleMedium),
                  ),
                ),
                if (proposal.added)
                  const SizedBox(height: 48)
                else
                  IconButton(
                    tooltip: texts.discard,
                    icon: const Icon(Icons.close),
                    onPressed: () => bloc.add(ProposalDiscarded(proposal.id)),
                  ),
              ],
            ),
            ProposalDetail(
              Icons.event_outlined,
              '${texts.daysSummary(draft.days)} · ${texts.dayPart(draft.dayPart)}',
              label: texts.whichDays,
            ),
            if (draft.cue.isNotEmpty)
              ProposalDetail(Icons.link, draft.cue, label: texts.goalCue),
            if (draft.minimalVersion.isNotEmpty)
              ProposalDetail(
                Icons.bolt_outlined,
                texts.minimalOf(draft.minimalVersion),
                label: texts.minimalVersion,
              ),
            const SizedBox(height: 8),
            if (proposal.added)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(texts.ideaAdded)),
                    ],
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton(
                    onPressed: () => bloc.add(ProposalAdded(proposal.id)),
                    child: Text(texts.addIdea),
                  ),
                  TextButton(
                    onPressed: () => unawaited(_edit(context)),
                    child: Text(texts.edit),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
