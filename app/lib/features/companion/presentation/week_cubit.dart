import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/companion/domain/companion_use_cases.dart';
import 'package:mismetas/features/companion/domain/week_review.dart';

final class WeekState extends Equatable {
  const WeekState({
    this.numbers,
    this.summary,
    this.isThinking = false,
    this.failure,
    this.left,
  });

  /// Nulo mientras se cuentan. No necesitan internet (RF-23.8).
  final WeekNumbers? numbers;
  final WeekSummary? summary;
  final bool isThinking;
  final CoachFailure? failure;
  final int? left;

  @override
  List<Object?> get props => [numbers, summary, isThinking, failure, left];
}

/// Abrir «Mi semana» es pedir el resumen (RF-23.5).
class WeekCubit extends Cubit<WeekState> {
  WeekCubit(this._companion) : super(const WeekState()) {
    unawaited(ask());
  }

  final CompanionUseCases _companion;

  Future<void> ask() async {
    final numbers = await _companion.weekNumbers();
    if (isClosed) return;
    // Sin nada que contar no se gasta una consulta.
    if (numbers.goals.isEmpty) return emit(WeekState(numbers: numbers));
    emit(WeekState(numbers: numbers, isThinking: true));
    final result = await _companion.summarizeWeek();
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => WeekState(
        numbers: numbers,
        summary: value.value,
        left: value.left,
      ),
      Err(:final failure) => WeekState(numbers: numbers, failure: failure),
    });
  }
}
