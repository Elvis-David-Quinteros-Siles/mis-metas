import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/companion/domain/companion.dart';
import 'package:mismetas/features/companion/domain/companion_use_cases.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

final class OrderState extends Equatable {
  const OrderState({
    this.pending,
    this.minutes = 30,
    this.isThinking = false,
    this.offer,
    this.left,
  });

  /// Lo que falta hoy. Nulo mientras se lee.
  final List<TrackedGoal>? pending;

  /// Cuánto tiempo tiene la persona.
  final int minutes;
  final bool isThinking;
  final OrderOffer? offer;
  final int? left;

  /// Lo que se sabe que duran las metas que faltan.
  int get knownMinutes => (pending ?? const []).fold(
    0,
    (sum, goal) =>
        sum +
        switch (goal.goal.details.measure) {
          Minutes(:final minutes) => minutes,
          _ => 0,
        },
  );

  OrderState copyWith({
    List<TrackedGoal>? pending,
    int? minutes,
    bool? isThinking,
    OrderOffer? offer,
    int? left,
  }) => OrderState(
    pending: pending ?? this.pending,
    minutes: minutes ?? this.minutes,
    isThinking: isThinking ?? this.isThinking,
    offer: offer ?? this.offer,
    left: left ?? this.left,
  );

  @override
  List<Object?> get props => [pending, minutes, isThinking, offer, left];
}

/// Ordenar lo que falta hoy (RF-23.6).
class OrderCubit extends Cubit<OrderState> {
  OrderCubit(this._companion) : super(const OrderState()) {
    unawaited(_start());
  }

  final CompanionUseCases _companion;

  Future<void> _start() async {
    final pending = await _companion.pendingToday();
    if (isClosed) return;
    emit(state.copyWith(pending: pending));
    if (await _companion.left() case Ok(:final value) when !isClosed) {
      emit(state.copyWith(left: value));
    }
  }

  void choose(int minutes) => emit(state.copyWith(minutes: minutes));

  Future<void> propose() async {
    if (state.isThinking) return;
    emit(state.copyWith(isThinking: true));
    final offer = await _companion.offerOrder(state.minutes);
    final pending = await _companion.pendingToday();
    if (isClosed) return;
    emit(
      state.copyWith(
        isThinking: false,
        offer: offer,
        pending: pending,
        left: offer.left,
      ),
    );
  }

  Future<void> use() async {
    if (state.offer case final offer?) await _companion.useOrder(offer.order);
  }
}
