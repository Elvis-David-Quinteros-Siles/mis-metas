import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/journal/domain/journal_use_cases.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/month/domain/month_review.dart';
import 'package:mismetas/features/month/domain/year_summary.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';

/// Lo que Hoy ofrece: una sola cosa a la vez, en este orden (S-154).
sealed class OfferState extends Equatable {
  const OfferState();

  @override
  List<Object?> get props => [];

  @override
  bool get stringify => false;
}

final class OfferLoading extends OfferState {
  const OfferLoading();
}

final class NoOffer extends OfferState {
  const NoOffer();
}

/// Llegó el día de abrir una carta (RF-34.3).
final class LetterOffered extends OfferState {
  const LetterOffered(this.letter);

  final Letter letter;

  @override
  List<Object?> get props => [letter];
}

/// La revisión del mes anterior (RF-33.6).
final class ReviewOffered extends OfferState {
  const ReviewOffered(this.month, this.sunny);

  final Month month;
  final int sunny;

  @override
  List<Object?> get props => [month, sunny];
}

/// El resumen del año (RF-34.6).
final class YearOffered extends OfferState {
  const YearOffered(this.year, this.sunny);

  final int year;
  final int sunny;

  @override
  List<Object?> get props => [year, sunny];
}

/// Qué ofrece Hoy. Fuera de la época de una revisión solo mira las cartas,
/// para no frenar la apertura.
class OfferCubit extends Cubit<OfferState> {
  OfferCubit(this._goals, this._journal, this._planner)
    : super(const OfferLoading()) {
    _journalChanges = _journal.watch().listen((journal) {
      _written = journal;
      _show();
    }, onError: (Object _) => emit(const NoOffer()));
    refresh();
  }

  final GoalUseCases _goals;
  final JournalUseCases _journal;
  final PlannerUseCases _planner;
  late final StreamSubscription<void> _journalChanges;
  final _seasonChanges = <StreamSubscription<void>>[];
  Journal? _written;
  List<TrackedGoal>? _latest;
  Planner? _plans;
  LocalDate? _day;

  static bool _isSeason(LocalDate today) =>
      isReviewTime(today) || yearInSeason(today) != null;

  /// La app volvió a primer plano: puede ser otro día.
  void refresh() {
    final today = _goals.today;
    if (_day == today) return;
    _day = today;
    if (!_isSeason(today)) {
      unawaited(_stop());
    } else if (_seasonChanges.isEmpty) {
      _seasonChanges.addAll([
        _goals.watchGoals().listen((goals) {
          _latest = goals;
          _show();
          // Sin las metas, las cartas se ofrecen igual.
        }, onError: (Object _) => _latest = const []),
        _planner.watch().listen((plans) {
          _plans = plans;
          _show();
        }, onError: (Object _) => _plans = const Planner()),
      ]);
    }
    _show();
  }

  /// La vio o dijo «Ahora no»: no se ofrece otra vez.
  Future<void> answered() async {
    switch (state) {
      case ReviewOffered(:final month):
        emit(const NoOffer());
        await _journal.reviewOffered(month.dayAt(1));
      case YearOffered(:final year):
        emit(const NoOffer());
        await _journal.yearOffered(year);
      case OfferLoading() || NoOffer() || LetterOffered():
    }
  }

  Future<JournalResult> open(Letter letter) => _journal.openLetter(letter);

  void _show() {
    final journal = _written;
    if (journal == null) return;
    final today = _goals.today;
    if (letterToOffer(journal.letters, today) case final letter?) {
      return emit(LetterOffered(letter));
    }
    if (!_isSeason(today)) return emit(const NoOffer());
    final (goals, plans) = (_latest, _plans);
    if (goals == null || plans == null) return;
    emit(
      _review(goals, journal, today) ??
          _year(goals, journal, plans, today) ??
          const NoOffer(),
    );
  }

  static OfferState? _review(
    List<TrackedGoal> goals,
    Journal journal,
    LocalDate today,
  ) {
    final month = reviewToOffer(
      goals,
      [...journal.notes.values],
      today: today,
      offered: switch (journal.offeredMonth) {
        null => null,
        final date => Month.of(date),
      },
    );
    return month == null
        ? null
        : ReviewOffered(
            month,
            MonthSummary.of(goals, month, today: today).sunnyDays.length,
          );
  }

  static OfferState? _year(
    List<TrackedGoal> goals,
    Journal journal,
    Planner plans,
    LocalDate today,
  ) {
    final summary = yearToOffer(
      goals,
      journal.wins,
      plans.projects.map((p) => p.project),
      today: today,
      offered: journal.offeredYear,
    );
    return summary == null ? null : YearOffered(summary.year, summary.sunny);
  }

  Future<void> _stop() async {
    final changes = [..._seasonChanges];
    _seasonChanges.clear();
    for (final change in changes) {
      await change.cancel();
    }
  }

  @override
  Future<void> close() async {
    await _journalChanges.cancel();
    await _stop();
    return super.close();
  }
}
