import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/journal/domain/journal_use_cases.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/month/domain/month_review.dart';

sealed class ReviewState extends Equatable {
  const ReviewState();

  @override
  List<Object?> get props => [];

  /// Lleva lo que la persona escribe.
  @override
  bool get stringify => false;
}

final class ReviewLoading extends ReviewState {
  const ReviewLoading();
}

final class ReviewError extends ReviewState {
  const ReviewError();
}

final class ReviewReady extends ReviewState {
  const ReviewReady(this.summary, this.answers);

  final MonthReviewSummary summary;
  final MonthReview answers;

  @override
  List<Object?> get props => [summary, answers];
}

/// La revisión de un mes y sus dos respuestas (RF-33.5).
class ReviewCubit extends Cubit<ReviewState> {
  ReviewCubit(this._goals, this._journal, this.month)
    : super(const ReviewLoading()) {
    _goalChanges = _goals.watchGoals().listen((goals) {
      _latest = goals;
      _show();
    }, onError: _fail);
    _journalChanges = _journal.watch().listen((journal) {
      _written = journal;
      _show();
    }, onError: _fail);
  }

  final GoalUseCases _goals;
  final JournalUseCases _journal;
  final Month month;
  late final StreamSubscription<void> _goalChanges;
  late final StreamSubscription<void> _journalChanges;
  List<TrackedGoal>? _latest;
  Journal? _written;

  /// Guarda solo si algo cambió.
  Future<JournalResult> save({
    required String helped,
    required String change,
  }) async {
    final answers = MonthReview(
      month.dayAt(1),
      helped: helped.trim(),
      change: change.trim(),
    );
    return switch (state) {
      ReviewReady(answers: final saved) when saved != answers =>
        await _journal.saveReview(answers),
      _ => const Ok(null),
    };
  }

  void _show() {
    final (goals, journal) = (_latest, _written);
    if (goals == null || journal == null) return;
    emit(
      ReviewReady(
        MonthReviewSummary.of(
          goals,
          [...journal.notes.values],
          month,
          today: _goals.today,
        ),
        journal.reviewOf(month.dayAt(1)),
      ),
    );
  }

  void _fail(Object _) => emit(const ReviewError());

  @override
  Future<void> close() async {
    await _goalChanges.cancel();
    await _journalChanges.cancel();
    return super.close();
  }
}
