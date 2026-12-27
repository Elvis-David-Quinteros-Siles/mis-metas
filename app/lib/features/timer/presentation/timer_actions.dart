import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/timer/presentation/timer_bloc.dart';

/// Empieza el tiempo de [goal] y abre el modo enfoque. Con otro en marcha,
/// muestra ese: solo hay uno a la vez (RF-21.8).
void openTimer(BuildContext context, TrackedGoal goal) {
  final bloc = context.read<TimerBloc>();
  if (bloc.state is! TimerActive) bloc.add(TimerStarted(goal));
  unawaited(context.push(Routes.focus));
}

/// «12:30». Se redondea hacia arriba para empezar en el tiempo completo.
String clockText(Duration remaining) {
  final seconds = (remaining.inMilliseconds / 1000).ceil();
  return '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}';
}
