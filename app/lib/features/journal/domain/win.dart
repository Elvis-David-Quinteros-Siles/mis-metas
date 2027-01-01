import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/planner/domain/planner.dart';

/// Algo que la persona agregó a mano a «Lo logré» (RF-34.4).
final class Win extends Equatable {
  const Win({required this.id, required this.text, required this.date});

  static const maxText = 200;

  final String id;
  final String text;
  final LocalDate date;

  @override
  List<Object?> get props => [id, text, date];

  /// Su texto no se escribe en ningún registro.
  @override
  bool get stringify => false;
}

/// Una línea de «Lo logré»: algo escrito a mano o una meta grande terminada.
final class Achieved extends Equatable {
  Achieved.win(Win this.win) : text = win.text, date = win.date, project = null;

  Achieved.project(Project this.project, this.date)
    : text = project.name,
      win = null;

  final String text;
  final LocalDate date;
  final Win? win;
  final Project? project;

  @override
  List<Object?> get props => [text, date, win, project];

  @override
  bool get stringify => false;
}

/// Lo más reciente primero.
List<Achieved> achievedOf(Iterable<Win> wins, Iterable<Project> projects) =>
    [
      for (final win in wins) Achieved.win(win),
      for (final project in projects)
        if (project.finishedOn case final date?)
          Achieved.project(project, date),
    ]..sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : a.text.compareTo(b.text);
    });
