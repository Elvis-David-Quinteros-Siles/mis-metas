import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/journal/domain/journal_use_cases.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/month/domain/month_review.dart';

sealed class ReviewOfferState extends Equatable {
  const ReviewOfferState();

  @override
  List<Object?> get props => [];
}

final class ReviewOfferLoading extends ReviewOfferState {
  const ReviewOfferLoading();
}

final class NoReviewOffer extends ReviewOfferState {
  const NoReviewOffer();
}

final class ReviewOffered extends ReviewOfferState {
  const ReviewOffered(this.month, this.sunny);

  final Month month;
  final int sunny;

  @override
  List<Object?> get props => [month, sunny];
}

/// Si Hoy ofrece la revisión del mes anterior (RF-33.6). Fuera de los primeros
/// días del mes no lee nada, para no frenar la apertura.
class ReviewOfferCubit extends Cubit<ReviewOfferState> {
  ReviewOfferCubit(this._goals, this._journal)
    : super(const ReviewOfferLoading()) {
    refresh();
  }

  final GoalUseCases _goals;
  final JournalUseCases _journal;
  StreamSubscription<void>? _goalChanges;
  StreamSubscription<void>? _journalChanges;
  List<TrackedGoal>? _latest;
  Journal? _written;
  LocalDate? _day;

  /// La app volvió a primer plano: puede ser otro día.
  void refresh() {
    final today = _goals.today;
    if (_day == today) return;
    _day = today;
    if (!isReviewTime(today)) {
      unawaited(_stop());
      return emit(const NoReviewOffer());
    }
    if (_journalChanges != null) return _show();
    _journalChanges = _journal.watch().listen((journal) {
      _written = journal;
      _show();
    }, onError: _fail);
    _goalChanges = _goals.watchGoals().listen((goals) {
      _latest = goals;
      _show();
    }, onError: _fail);
  }

  /// La vio o dijo «Ahora no»: no se ofrece otra vez.
  Future<void> answered() async {
    final state = this.state;
    if (state is! ReviewOffered) return;
    emit(const NoReviewOffer());
    await _journal.reviewOffered(state.month.dayAt(1));
  }

  void _show() {
    final (goals, journal) = (_latest, _written);
    if (goals == null || journal == null) return;
    final month = reviewToOffer(
      goals,
      [...journal.notes.values],
      today: _goals.today,
      offered: switch (journal.offeredMonth) {
        null => null,
        final date => Month.of(date),
      },
    );
    emit(
      month == null
          ? const NoReviewOffer()
          : ReviewOffered(
              month,
              MonthSummary.of(
                goals,
                month,
                today: _goals.today,
              ).sunnyDays.length,
            ),
    );
  }

  void _fail(Object _) => emit(const NoReviewOffer());

  Future<void> _stop() async {
    final changes = [?_goalChanges, ?_journalChanges];
    _goalChanges = null;
    _journalChanges = null;
    for (final change in changes) {
      await change.cancel();
    }
  }

  @override
  Future<void> close() async {
    await _stop();
    return super.close();
  }
}
