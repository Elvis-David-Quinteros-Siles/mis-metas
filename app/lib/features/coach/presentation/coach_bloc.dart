import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';

sealed class CoachEvent {
  const CoachEvent();
}

final class IdeasRequested extends CoachEvent {
  const IdeasRequested(this.wish);
  final Wish wish;
}

final class ImprovementRequested extends CoachEvent {
  const ImprovementRequested(this.text, this.why);
  final String text;
  final String why;
}

/// Repite la última consulta.
final class CoachRetried extends CoachEvent {
  const CoachRetried();
}

final class ProposalAdded extends CoachEvent {
  const ProposalAdded(this.id);
  final int id;
}

/// La persona la cambió y ya la guardó desde el formulario.
final class ProposalEdited extends CoachEvent {
  const ProposalEdited(this.id);
  final int id;
}

final class ProposalDiscarded extends CoachEvent {
  const ProposalDiscarded(this.id);
  final int id;
}

final class Proposal extends Equatable {
  const Proposal(this.id, this.draft, {this.added = false});

  final int id;
  final GoalDraft draft;
  final bool added;

  @override
  List<Object?> get props => [id, draft, added];
}

sealed class CoachState extends Equatable {
  const CoachState();

  @override
  List<Object?> get props => [];
}

/// Todavía no se preguntó nada.
final class CoachAsking extends CoachState {
  const CoachAsking();
}

final class CoachThinking extends CoachState {
  const CoachThinking();
}

final class CoachReady extends CoachState {
  const CoachReady(this.proposals, {this.notSaved = false});

  final List<Proposal> proposals;

  /// No se pudo guardar una. Dura un solo estado.
  final bool notSaved;

  @override
  List<Object?> get props => [proposals, notSaved];
}

final class CoachSupported extends CoachState {
  const CoachSupported(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

final class CoachFailed extends CoachState {
  const CoachFailed(this.failure);
  final CoachFailure failure;

  @override
  List<Object?> get props => [failure];
}

class CoachBloc extends Bloc<CoachEvent, CoachState> {
  CoachBloc(this._coach, this._goals) : super(const CoachAsking()) {
    on<IdeasRequested>(
      (event, emit) => _ask(emit, () => _coach.suggest(event.wish)),
    );
    on<ImprovementRequested>(
      (event, emit) => _ask(emit, () => _coach.improve(event.text, event.why)),
    );
    on<CoachRetried>((event, emit) async {
      if (_question case final question?) await _ask(emit, question);
    });
    on<ProposalAdded>(_add);
    on<ProposalEdited>((event, emit) => _markAdded(emit, event.id));
    on<ProposalDiscarded>((event, emit) {
      if (state case CoachReady(:final proposals)) {
        emit(
          CoachReady([
            for (final p in proposals)
              if (p.id != event.id) p,
          ]),
        );
      }
    });
  }

  final CoachUseCases _coach;
  final GoalUseCases _goals;
  final _saving = <int>{};
  Future<Result<CoachAnswer, CoachFailure>> Function()? _question;

  Future<void> _ask(
    Emitter<CoachState> emit,
    Future<Result<CoachAnswer, CoachFailure>> Function() question,
  ) async {
    if (state is CoachThinking) return;
    _question = question;
    emit(const CoachThinking());
    emit(switch (await question()) {
      Ok(value: CoachProposals(:final drafts)) => CoachReady([
        for (final (id, draft) in drafts.indexed) Proposal(id, draft),
      ]),
      Ok(value: CoachSupport(:final message)) => CoachSupported(message),
      Err(:final failure) => CoachFailed(failure),
    });
  }

  Future<void> _add(ProposalAdded event, Emitter<CoachState> emit) async {
    final current = state;
    if (current is! CoachReady) return;
    final proposal = current.proposals
        .where((p) => p.id == event.id && !p.added)
        .firstOrNull;
    if (proposal == null || !_saving.add(event.id)) return;
    final result = await _goals.create(proposal.draft);
    _saving.remove(event.id);
    switch (result) {
      case Ok():
        _markAdded(emit, event.id);
      case Err():
        if (state case CoachReady(:final proposals)) {
          emit(CoachReady(proposals, notSaved: true));
          emit(CoachReady(proposals));
        }
    }
  }

  void _markAdded(Emitter<CoachState> emit, int id) {
    if (state case CoachReady(:final proposals)) {
      emit(
        CoachReady([
          for (final p in proposals)
            p.id == id ? Proposal(id, p.draft, added: true) : p,
        ]),
      );
    }
  }
}
