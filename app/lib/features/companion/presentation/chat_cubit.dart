import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/companion/domain/chat.dart';
import 'package:mismetas/features/companion/domain/companion_use_cases.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

final class ChatState extends Equatable {
  const ChatState({
    this.messages,
    this.goals = const {},
    this.isThinking = false,
    this.failure,
    this.left,
    this.notSaved = false,
  });

  /// Nulo mientras se leen.
  final List<ChatMessage>? messages;

  /// El texto de cada meta, por su id.
  final Map<String, String> goals;
  final bool isThinking;
  final CoachFailure? failure;
  final int? left;

  /// Una propuesta que no se pudo guardar. Dura un solo estado.
  final bool notSaved;

  /// El último mensaje se quedó sin respuesta.
  bool get isUnanswered =>
      !isThinking && messages?.lastOrNull?.author == ChatAuthor.person;

  ChatState copyWith({
    List<ChatMessage>? messages,
    Map<String, String>? goals,
    bool? isThinking,
    CoachFailure? Function()? failure,
    int? left,
    bool notSaved = false,
  }) => ChatState(
    messages: messages ?? this.messages,
    goals: goals ?? this.goals,
    isThinking: isThinking ?? this.isThinking,
    failure: failure == null ? this.failure : failure(),
    left: left ?? this.left,
    notSaved: notSaved,
  );

  @override
  List<Object?> get props => [
    messages,
    goals,
    isThinking,
    failure,
    left,
    notSaved,
  ];

  @override
  bool get stringify => false;
}

class ChatCubit extends Cubit<ChatState> {
  ChatCubit(this._companion) : super(const ChatState()) {
    _messages = _companion.watchMessages().listen(
      (messages) => emit(state.copyWith(messages: messages)),
    );
    _goals = _companion.watchGoals().listen(
      (goals) => emit(
        state.copyWith(
          goals: {for (final g in goals) g.goal.id: g.goal.details.text},
        ),
      ),
    );
    unawaited(refreshLeft());
  }

  final CompanionUseCases _companion;
  late final StreamSubscription<List<ChatMessage>> _messages;
  late final StreamSubscription<List<TrackedGoal>> _goals;
  bool _isSaving = false;

  /// También al volver de la semana o del orden, que gastan consultas.
  Future<void> refreshLeft() async {
    if (await _companion.left() case Ok(:final value) when !isClosed) {
      emit(state.copyWith(left: value));
    }
  }

  Future<void> send(String text) => _ask(() => _companion.send(text));

  Future<void> retry() => _ask(_companion.retry);

  Future<void> _ask(
    Future<Result<int, CoachFailure>> Function() question,
  ) async {
    if (state.isThinking) return;
    emit(state.copyWith(isThinking: true, failure: () => null));
    final result = await question();
    // La respuesta ya quedó guardada: se verá al volver.
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => state.copyWith(isThinking: false, left: value),
      Err(:final failure) => state.copyWith(
        isThinking: false,
        failure: () => failure,
        left: failure == CoachFailure.limit ? 0 : null,
      ),
    });
  }

  Future<void> accept(int messageId, int index) async {
    if (_isSaving) return;
    _isSaving = true;
    final result = await _companion.acceptProposal(messageId, index);
    _isSaving = false;
    if (result is Err && !isClosed) {
      emit(state.copyWith(notSaved: true));
      emit(state.copyWith());
    }
  }

  Future<void> discard(int messageId, int index) =>
      _companion.decide(messageId, index, ProposalState.discarded);

  Future<void> forget() async {
    await _companion.forgetConversation();
    if (!isClosed) emit(state.copyWith(failure: () => null));
  }

  @override
  Future<void> close() async {
    await _messages.cancel();
    await _goals.cancel();
    return super.close();
  }
}
