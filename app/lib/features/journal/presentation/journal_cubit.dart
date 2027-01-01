import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/journal/domain/journal_use_cases.dart';

sealed class JournalState extends Equatable {
  const JournalState();

  @override
  List<Object?> get props => [];
}

final class JournalLoading extends JournalState {
  const JournalLoading();
}

final class JournalError extends JournalState {
  const JournalError();
}

final class JournalReady extends JournalState {
  const JournalReady(this.journal);

  final Journal journal;

  @override
  List<Object?> get props => [journal];
}

/// Las notas, para Hoy y «Tu mes».
class JournalCubit extends Cubit<JournalState> {
  JournalCubit(this._journal) : super(const JournalLoading()) {
    _changes = _journal.watch().listen(
      (journal) => emit(JournalReady(journal)),
      onError: (Object _) => emit(const JournalError()),
    );
  }

  final JournalUseCases _journal;
  late final StreamSubscription<void> _changes;

  bool canWrite(LocalDate date) =>
      DayNote.canWrite(date, today: _journal.today);

  Future<JournalResult> delete(LocalDate date) =>
      _journal.saveNote(DayNote(date));

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
