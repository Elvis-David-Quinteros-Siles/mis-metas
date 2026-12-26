import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/coach/presentation/coach_bloc.dart';
import 'package:mismetas/features/coach/presentation/coach_widgets.dart';
import 'package:mismetas/features/coach/presentation/templates.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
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
          appBar: AppBar(
            title: Text(texts.helpMeChoose),
            actions: [
              if (state is CoachAsking || state is CoachThinking)
                TextButton(
                  onPressed: () => context.pop(),
                  child: Text(texts.skip),
                ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: switch (state) {
                        CoachAsking() => _question(texts),
                        CoachThinking() => const CoachWaiting(),
                        final CoachReady ready => _Proposals(ready),
                        CoachSupported(:final message) => CoachMessage(
                          message,
                          icon: Icons.favorite_outline,
                        ),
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
        Text(
          texts.progress(_step + 1, _questions),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(title, style: theme.appBarTheme.titleTextStyle),
        ),
        const SizedBox(height: 16),
        switch (_step) {
          0 => _answer(
            _wish,
            title,
            texts.askWishHelp,
            error: _wishMissing ? texts.wishRequired : null,
          ),
          1 => _answer(_why, title, texts.canBeEmpty),
          _ => Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final part in DayPart.values)
                ChoiceChip(
                  label: Text(texts.dayPart(part)),
                  selected: _part == part,
                  onSelected: (_) => setState(() => _part = part),
                ),
            ],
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
      autofocus: true,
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
