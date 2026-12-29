import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';

enum ChatAuthor {
  person,
  coach,

  /// El mensaje de apoyo ante un peligro (RF-23.4). No lo escribe la IA.
  support,
}

enum ProposalState { pending, accepted, discarded }

/// Nada se guarda hasta que la persona la acepta (RF-23.3).
final class ChatProposal extends Equatable {
  const ChatProposal(
    this.draft, {
    this.goalId,
    this.state = ProposalState.pending,
  });

  final GoalDraft draft;

  /// La meta que cambia, o nulo si es nueva.
  final String? goalId;
  final ProposalState state;

  ChatProposal withState(ProposalState state) =>
      ChatProposal(draft, goalId: goalId, state: state);

  /// Un cambio toca solo el texto, la rutina y la versión mínima (RF-23.3). Lo
  /// que la propuesta no dice se conserva.
  GoalDraft appliedTo(GoalDraft current) => current.copyWith(
    text: draft.text,
    cue: draft.cue.isEmpty ? null : draft.cue,
    minimalVersion: draft.minimalVersion.isEmpty ? null : draft.minimalVersion,
  );

  @override
  List<Object?> get props => [draft, goalId, state];
}

final class ChatMessage extends Equatable {
  const ChatMessage(
    this.author,
    this.text, {
    this.proposals = const [],
    this.id = 0,
  });

  /// RF-23.2.
  static const maxLength = 500;

  static bool canSend(String text) {
    final length = text.trim().runes.length;
    return length > 0 && length <= maxLength;
  }

  /// 0 si todavía no se guardó.
  final int id;
  final ChatAuthor author;
  final String text;
  final List<ChatProposal> proposals;

  ChatMessage withProposal(int index, ProposalState state) => ChatMessage(
    author,
    text,
    id: id,
    proposals: [
      for (final (i, p) in proposals.indexed)
        i == index ? p.withState(state) : p,
    ],
  );

  @override
  List<Object?> get props => [id, author, text, proposals];

  @override
  bool get stringify => false;
}
