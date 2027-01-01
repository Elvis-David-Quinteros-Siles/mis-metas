import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/journal/domain/journal_use_cases.dart';

sealed class DayNoteState extends Equatable {
  const DayNoteState();

  @override
  List<Object?> get props => [];

  /// Lleva lo que la persona escribe.
  @override
  bool get stringify => false;
}

final class DayNoteLoading extends DayNoteState {
  const DayNoteLoading();
}

final class DayNoteError extends DayNoteState {
  const DayNoteError();
}

final class DayNoteWriting extends DayNoteState {
  const DayNoteWriting(this.draft, {required this.isToday});

  final DayNote draft;
  final bool isToday;

  @override
  List<Object?> get props => [draft, isToday];
}

/// Dos versiones de la misma nota (S-110).
final class DayNoteChoice extends DayNoteState {
  const DayNoteChoice({required this.mine, required this.other});

  final DayNote mine;
  final DayNote other;

  @override
  List<Object?> get props => [mine, other];
}

/// Escribir la nota y el ánimo de una fecha, o elegir entre dos versiones.
class DayNoteCubit extends Cubit<DayNoteState> {
  DayNoteCubit(this._journal, this._date) : super(const DayNoteLoading()) {
    _changes = _journal.watch().listen(
      _show,
      onError: (Object _) => emit(const DayNoteError()),
    );
  }

  final JournalUseCases _journal;
  final LocalDate _date;
  late final StreamSubscription<void> _changes;

  /// Lo guardado la última vez que se miró.
  late DayNote _stored;

  LocalDate get today => _journal.today;

  /// Tocar el mismo ánimo lo quita.
  void pick(Mood mood) {
    if (state case DayNoteWriting(:final draft)) {
      _write(
        DayNote(
          _date,
          text: draft.text,
          mood: draft.mood == mood ? null : mood,
        ),
      );
    }
  }

  void write(String text) {
    if (state case DayNoteWriting(:final draft)) {
      _write(DayNote(_date, text: text, mood: draft.mood));
    }
  }

  /// Guarda solo si algo cambió.
  Future<JournalResult> save() async => switch (state) {
    DayNoteWriting(:final draft) when _clean(draft) != _stored =>
      await _journal.saveNote(draft),
    _ => const Ok(null),
  };

  Future<JournalResult> keep(DayNote chosen) => _journal.keep(chosen);

  void _write(DayNote draft) =>
      emit(DayNoteWriting(draft, isToday: _date == today));

  void _show(Journal journal) {
    final arrived = journal.noteOn(_date);
    final before = state;
    final mine = switch (before) {
      _ when journal.conflicts[_date] != null => journal.conflicts[_date],
      // Llegó otra mientras se escribía.
      DayNoteWriting(:final draft)
          when arrived != _stored &&
              _clean(draft) != _stored &&
              _clean(draft) != arrived =>
        _clean(draft),
      // Lo escrito aquí espera hasta que se elija.
      DayNoteChoice(:final mine) when arrived != mine => mine,
      _ => null,
    };
    final isNew = before is! DayNoteWriting || arrived != _stored;
    _stored = arrived;
    if (mine != null) {
      emit(DayNoteChoice(mine: mine, other: arrived));
    } else if (isNew) {
      _write(arrived);
    }
  }

  static DayNote _clean(DayNote note) =>
      DayNote(note.date, text: note.text.trim(), mood: note.mood);

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
