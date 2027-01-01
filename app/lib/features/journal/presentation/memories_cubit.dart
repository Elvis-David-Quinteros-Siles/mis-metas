import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/journal/domain/journal_use_cases.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/journal/domain/win.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';

sealed class MemoriesState extends Equatable {
  const MemoriesState();

  @override
  List<Object?> get props => [];

  /// Lleva lo que la persona escribe.
  @override
  bool get stringify => false;
}

final class MemoriesLoading extends MemoriesState {
  const MemoriesLoading();
}

final class MemoriesError extends MemoriesState {
  const MemoriesError();
}

final class MemoriesReady extends MemoriesState {
  const MemoriesReady({
    required this.letters,
    required this.achieved,
    required this.notes,
  });

  /// Por la fecha en que se abren.
  final List<Letter> letters;
  final List<Achieved> achieved;

  /// La más nueva primero.
  final List<DayNote> notes;

  List<Letter> get closed => [
    for (final letter in letters)
      if (!letter.isOpened) letter,
  ];

  /// La última abierta primero.
  List<Letter> get opened => [
    for (final letter in letters)
      if (letter.isOpened) letter,
  ]..sort((a, b) => b.openedOn!.compareTo(a.openedOn!));

  Letter? letter(String id) => letters.where((l) => l.id == id).firstOrNull;

  @override
  List<Object?> get props => [letters, achieved, notes];
}

/// «Recuerdos»: cartas, «Lo logré» y notas (RF-34).
class MemoriesCubit extends Cubit<MemoriesState> {
  MemoriesCubit(this._journal, PlannerUseCases planner)
    : super(const MemoriesLoading()) {
    _journalChanges = _journal.watch().listen((journal) {
      _written = journal;
      _show();
    }, onError: _fail);
    _plannerChanges = planner.watch().listen((plans) {
      _plans = plans;
      _show();
    }, onError: _fail);
  }

  final JournalUseCases _journal;
  late final StreamSubscription<void> _journalChanges;
  late final StreamSubscription<void> _plannerChanges;
  Journal? _written;
  Planner? _plans;

  LocalDate get today => _journal.today;

  bool canWrite(LocalDate date) => DayNote.canWrite(date, today: today);

  Future<JournalResult> write(String text, LocalDate openOn) =>
      _journal.writeLetter(text, openOn);

  Future<JournalResult> open(Letter letter) => _journal.openLetter(letter);

  Future<JournalResult> remove(Letter letter) => _journal.removeLetter(letter);

  Future<JournalResult> saveWin({
    required String text,
    required LocalDate date,
    String? id,
  }) => _journal.saveWin(text: text, date: date, id: id);

  Future<JournalResult> removeWin(Win win) => _journal.removeWin(win);

  void _show() {
    final (journal, plans) = (_written, _plans);
    if (journal == null || plans == null) return;
    emit(
      MemoriesReady(
        letters: journal.letters,
        achieved: achievedOf(
          journal.wins,
          plans.projects.map((p) => p.project),
        ),
        notes: [...journal.notes.values]
          ..sort((a, b) => b.date.compareTo(a.date)),
      ),
    );
  }

  void _fail(Object _) => emit(const MemoriesError());

  @override
  Future<void> close() async {
    await _journalChanges.cancel();
    await _plannerChanges.cancel();
    return super.close();
  }
}
