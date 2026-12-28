import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/companion/domain/companion_use_cases.dart';
import 'package:mismetas/features/companion/domain/day_order.dart';

/// El último orden aceptado, aunque ya no sea de hoy.
class DayOrderCubit extends Cubit<DayOrder?> {
  DayOrderCubit(this._companion) : super(null) {
    _changes = _companion.watchOrder().listen(emit);
  }

  final CompanionUseCases _companion;
  late final StreamSubscription<DayOrder?> _changes;

  Future<void> remove() => _companion.forgetOrder();

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
