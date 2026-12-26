import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/onboarding/domain/guide.dart';

/// Pasa a verdadero cuando toca abrir la guía de inicio.
class GuideCubit extends Cubit<bool> {
  GuideCubit(Guide guide) : super(false) {
    _opening = guide.opening().listen((_) => emit(true));
  }

  late final StreamSubscription<void> _opening;

  @override
  Future<void> close() {
    unawaited(_opening.cancel());
    return super.close();
  }
}
