import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/confirm_sheet.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/coach/presentation/coach_texts.dart';
import 'package:mismetas/features/coach/presentation/coach_widgets.dart';
import 'package:mismetas/features/companion/domain/chat.dart';
import 'package:mismetas/features/companion/presentation/chat_cubit.dart';
import 'package:mismetas/features/companion/presentation/companion_widgets.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';

/// Conversar con Sol (RF-23.2).
class ChatPage extends StatelessWidget {
  const ChatPage({super.key});

  static Future<void> _open(BuildContext context, String route) async {
    final cubit = context.read<ChatCubit>();
    await context.push(route);
    if (!cubit.isClosed) await cubit.refreshLeft();
  }

  Future<void> _forget(BuildContext context) async {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<ChatCubit>();
    final isSure = await showConfirmSheet(
      context,
      title: texts.forgetChatQuestion,
      help: texts.forgetChatHelp,
      confirm: texts.forgetChat,
    );
    if (isSure && !cubit.isClosed) await cubit.forget();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return BlocConsumer<ChatCubit, ChatState>(
      listenWhen: (_, state) => state.notSaved,
      listener: (context, _) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(texts.notSaved))),
      builder: (context, state) {
        final messages = state.messages;
        final isEmpty = messages?.isEmpty ?? true;
        return Scaffold(
          appBar: AppBar(
            title: SceneTitle(texts.solTitle, size: 25),
            actions: [
              if (!isEmpty) ...[
                IconButton(
                  tooltip: texts.seeMyWeek,
                  icon: const Icon(Icons.event_outlined),
                  onPressed: () => unawaited(_open(context, Routes.week)),
                ),
                IconButton(
                  tooltip: texts.forgetChat,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => unawaited(_forget(context)),
                ),
              ],
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: messages == null
                      ? const SizedBox.shrink()
                      : isEmpty
                      ? const _Start()
                      : _Messages(state),
                ),
                _Writer(state),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Start extends StatelessWidget {
  const _Start();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
      child: Column(
        children: [
          const SolAlone(150),
          Text(
            texts.solGreeting,
            textAlign: TextAlign.center,
            style: Theme.of(context).appBarTheme.titleTextStyle
                ?.copyWith(fontSize: 24),
          ),
          const SizedBox(height: 8),
          for (final (icon, title, help, onTap) in [
            (
              Icons.event_outlined,
              texts.seeMyWeek,
              texts.seeMyWeekHelp,
              () => ChatPage._open(context, Routes.week),
            ),
            (
              Icons.format_list_numbered_rounded,
              texts.orderMyDay,
              texts.orderMyDayHelp,
              () => ChatPage._open(context, Routes.order),
            ),
            (
              Icons.lightbulb_outline_rounded,
              texts.oneIdea,
              texts.oneIdeaHelp,
              () => context.read<ChatCubit>().send(texts.oneIdeaMessage),
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  leading: Icon(
                    icon,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(title),
                  subtitle: Text(help),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => unawaited(onTap()),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Messages extends StatelessWidget {
  const _Messages(this.state);

  final ChatState state;

  @override
  Widget build(BuildContext context) {
    final messages = state.messages!;
    // Al revés: lo último queda siempre a la vista, también con el teclado.
    final rows = [
      if (state.isThinking)
        const _Thinking()
      else if (state.isUnanswered)
        _Unanswered(state.failure),
      for (final (index, message) in messages.reversed.indexed)
        _Message(message, goals: state.goals, isLast: index == 0),
    ];
    return Align(
      alignment: Alignment.topCenter,
      child: ListView.separated(
        reverse: true,
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        itemCount: rows.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, index) => rows[index],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.isOwn, required this.child});

  final bool isOwn;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const round = Radius.circular(22);
    const tip = Radius.circular(6);
    return Align(
      alignment: isOwn ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: isOwn
            ? const EdgeInsets.only(left: 48)
            : const EdgeInsets.only(right: 24),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isOwn ? colors.primary : colors.surfaceContainerLow,
          border: isOwn ? null : Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.only(
            topLeft: round,
            topRight: round,
            bottomLeft: isOwn ? round : tip,
            bottomRight: isOwn ? tip : round,
          ),
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: isOwn ? colors.onPrimary : colors.onSurface),
          child: child,
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.message, {required this.goals, required this.isLast});

  final ChatMessage message;
  final Map<String, String> goals;
  final bool isLast;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Bubble(
        isOwn: message.author == ChatAuthor.person,
        child: Semantics(
          liveRegion: isLast && message.author != ChatAuthor.person,
          child: Text(message.text),
        ),
      ),
      for (final (index, proposal) in message.proposals.indexed)
        Padding(
          padding: const EdgeInsets.only(top: 10, right: 24),
          child: _ProposalCard(message.id, index, proposal, goals: goals),
        ),
    ],
  );
}

class _ProposalCard extends StatelessWidget {
  const _ProposalCard(
    this.messageId,
    this.index,
    this.proposal, {
    required this.goals,
  });

  final int messageId;
  final int index;
  final ChatProposal proposal;
  final Map<String, String> goals;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cubit = context.read<ChatCubit>();
    final draft = proposal.draft;
    final isNew = proposal.goalId == null;
    // Después de aceptar, la meta ya tiene otro texto.
    final changed = proposal.state == ProposalState.pending
        ? goals[proposal.goalId]
        : null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isNew
                  ? texts.newGoalProposal
                  : changed == null
                  ? texts.changeProposal
                  : texts.changeProposalOf(changed),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w800,
                fontVariations: const [FontVariation.weight(800)],
              ),
            ),
            const SizedBox(height: 4),
            Text(draft.text, style: theme.textTheme.titleMedium),
            // Un cambio conserva los días y el momento (S-98).
            if (isNew)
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
            const SizedBox(height: 10),
            switch (proposal.state) {
              ProposalState.pending => Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton(
                    onPressed: () => unawaited(cubit.accept(messageId, index)),
                    child: Text(texts.acceptProposal),
                  ),
                  TextButton(
                    onPressed: () => unawaited(cubit.discard(messageId, index)),
                    child: Text(texts.notNow),
                  ),
                ],
              ),
              ProposalState.accepted => _Decided(
                Icons.check_circle,
                isNew ? texts.ideaAdded : texts.goalChanged,
                color: theme.colorScheme.primary,
              ),
              ProposalState.discarded => _Decided(
                Icons.remove_circle_outline_rounded,
                texts.proposalDiscarded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            },
          ],
        ),
      ),
    );
  }
}

class _Decided extends StatelessWidget {
  const _Decided(this.icon, this.text, {required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 8),
        Expanded(child: Semantics(liveRegion: true, child: Text(text))),
      ],
    ),
  );
}

class _Thinking extends StatelessWidget {
  const _Thinking();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const SolAlone(56, mood: SolMood.thinking),
      const SizedBox(width: 8),
      Expanded(
        child: Semantics(
          liveRegion: true,
          child: Text(AppLocalizations.of(context).solThinking),
        ),
      ),
    ],
  );
}

class _Unanswered extends StatelessWidget {
  const _Unanswered(this.failure);

  /// Nulo si la app se cerró antes de la respuesta.
  final CoachFailure? failure;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            switch (failure) {
              null => texts.chatUnanswered,
              CoachFailure.offline => texts.chatOffline,
              CoachFailure.limit => texts.chatLimit,
              CoachFailure.tooLong ||
              CoachFailure.unavailable => texts.chatUnavailable,
            },
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        if (failure?.canRetry ?? true)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.refresh_rounded),
              label: Text(texts.retry),
              onPressed: () => unawaited(context.read<ChatCubit>().retry()),
            ),
          ),
      ],
    );
  }
}

class _Writer extends StatefulWidget {
  const _Writer(this.state);

  final ChatState state;

  @override
  State<_Writer> createState() => _WriterState();
}

class _WriterState extends State<_Writer> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    if (widget.state.isThinking || !ChatMessage.canSend(_text.text)) return;
    unawaited(context.read<ChatCubit>().send(_text.text));
    _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            QueriesLeft(widget.state.left),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _text,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: ChatMessage.maxLength,
                    textCapitalization: TextCapitalization.sentences,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.send,
                    // Al enviar, el teclado se queda para seguir conversando.
                    onEditingComplete: _send,
                    decoration: InputDecoration(
                      hintText: texts.writeToSol,
                      // El contador solo importa cerca del final.
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ListenableBuilder(
                  listenable: _text,
                  builder: (context, _) => IconButton.filled(
                    tooltip: texts.sendMessage,
                    icon: const Icon(Icons.arrow_upward_rounded),
                    onPressed:
                        widget.state.isThinking ||
                            !ChatMessage.canSend(_text.text)
                        ? null
                        : _send,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
